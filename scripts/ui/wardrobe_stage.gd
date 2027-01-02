class_name WardrobeStage
extends HubFilm
## Dove ci si veste: la sartoria nella via delle botteghe, dietro la porta della cabina (HubYard), col domatore
## davanti (chiesto da Davide il 2026-12-28: "un taglio molto più cinematografico"). Una ripresa sola: la
## telecamera arriva dal fondo della via e poi gira attorno a lui, un'inquadratura per lama (WardrobeShot). Un
## mondo a parte, che disegna solo mentre il guardaroba è aperto; i modelli si leggono in sottofondo (prepare) e
## finché non ci sono è buio. Non decide niente: cosa indossa e quale lama glielo dice WardrobeScreen. Tempo reale.

const CONFIG: WardrobeStageConfig = preload("res://data/config/wardrobe_stage.tres")
## Oltre questi gradi di spalle non prova più a guardare chi lo guarda.
const LOOKS_WITHIN: float = 70.0

var _yard: HubYard
var _is_asked: bool = false
var _was_seen: bool = false
var _row: int = 0
# Il giro su sé stesso: quanto è voltato in più, e da quanto sta fermo.
var _spin: float = 0.0
var _still: float = 0.0
var _blink: float = 1.0
var _since_blink: float = INF
var _light: float = 0.0
var _worn: TamerLook
var _class: ClassData


func _ready() -> void:
	super()
	_picture.set_shader_parameter(&"shade", CONFIG.shade)
	_path.cut_to(CONFIG.arrival)


## Comincia a leggere la via in sottofondo: da chiamare appena il guardaroba è a un passo.
func prepare() -> void:
	if _is_asked:
		return
	_is_asked = true
	for file: String in HubYard.files(HubYard.STREET):
		ResourceLoader.load_threaded_request(file)


## Si apre su questa lama. Se si era già qui la telecamera parte da dov'era (from); se no la prima volta arriva dal
## fondo della via.
func open(row: int, from: LakeShot = null) -> void:
	prepare()
	_world.size = _sharp_size()
	_row = row
	_spin = 0.0
	_still = 0.0
	_light = 0.0
	_blink = 1.0
	if from != null:
		_was_seen = true
		_path.cut_to(from)
		_path.go(_framed(row))
		_pose(true)
		_set_running(true)
		return
	_path.cut_to(_framed(row) if _was_seen else CONFIG.arrival)
	if not _was_seen:
		var long: WardrobeShot = _framed(row)
		long.travel = CONFIG.arrival_seconds
		_path.go(long)
	_pose(true)
	_set_running(true)


## La partita comincia: la via non serve più, e la memoria torna libera.
func forget() -> void:
	stop()
	if _yard != null:
		_yard.queue_free()
		_yard = null
	elif _is_asked:
		# Letta ma mai usata: chi legge in sottofondo la tiene finché non gliela si chiede.
		# (anche se intanto la scena cambia: per questo il fotogramma si chiede al motore e non a get_tree).
		var frames: SceneTree = Engine.get_main_loop() as SceneTree
		while not _is_read():
			await frames.process_frame
		for file: String in HubYard.files(HubYard.STREET):
			ResourceLoader.load_threaded_get(file)
	_is_asked = false


## La via è pronta e si vede.
func is_there() -> bool:
	return _yard != null


## Quanto manca alle scritte, da quando si apre.
func words_after() -> float:
	return CONFIG.words_after.y if _was_seen else CONFIG.words_after.x


func look_at_row(row: int) -> void:
	if row == _row:
		return
	_row = row
	_still = 0.0
	_spin = 0.0
	_path.go(_framed(row))
	_pose(false)


## Vestito così; tones = i colori del set. Se cambia qualcosa la lampadina manca un colpo.
func dress(look: TamerLook, tamer_class: ClassData, tones: EnamelTones) -> void:
	var rim: Color = CONFIG.tones.rim.lerp(tones.tones[3], CONFIG.rim_of_set)
	if _worn != null and _worn.is_same(look) and _class == tamer_class:
		return
	_worn = look.copy()
	_class = tamer_class
	_tamer.wear_look(look, tamer_class)
	# Vestito di nuovo comincia da fermo: la posa va richiesta.
	_tamer.act(&"", 0.0)
	_tamer.act(CONFIG.shots[_row].pose, 0.0)
	_light_tamer(CONFIG.tones, rim, CONFIG.light_from)
	_refit()
	_still = 0.0
	_spin = 0.0
	if is_running() and _since_blink >= CONFIG.blink_rest:
		_since_blink = 0.0
		_blink = CONFIG.blink_low


func _process(delta: float) -> void:
	if _yard == null:
		if not _is_read():
			_tell_light()
			return
		_raise()
		return
	delta = minf(delta, LONGEST_STEP)
	_was_seen = true
	_light = minf(_light + delta / CONFIG.fade_seconds, 1.0)
	_since_blink += delta
	_blink = minf(_blink + delta * (1.0 - CONFIG.blink_low) / CONFIG.blink_seconds, 1.0)
	_tell_light()
	_turn_round(delta)
	_path.advance(delta)
	_aim()
	_yard.live(delta, _tamer.position)
	_mirror.follow(_camera, Vector2(_world.size), HUB.mirror_share)


# --- Per le prove -------------------------------------------------------------------------------

func yard() -> HubYard:
	return _yard


## Di quanti gradi è voltato rispetto all'inquadratura.
func spun() -> float:
	return _spin


func worn() -> TamerLook:
	return _worn


## Corpo, sciarpa e un pezzo per posto, come li monta GearOutfit.
func pieces() -> Array[GearPieceData]:
	var look: TamerLook = _worn if _worn != null else TamerLook.new()
	return GearOutfit.layers(_tamer.wardrobe, look.pieces(_class, _tamer.wardrobe))


# --- Dentro -------------------------------------------------------------------------------------

func _place() -> Vector3:
	return Vector3(CONFIG.place.x, 0.0, CONFIG.place.y)


func _is_read() -> bool:
	return Array(HubYard.files(HubYard.STREET)).all(func(file: String) -> bool: return ResourceLoader.load_threaded_get_status(file) != ResourceLoader.THREAD_LOAD_IN_PROGRESS)


func _raise() -> void:
	var here: HubConfig = HUB.duplicate() as HubConfig
	here.yard_lights = CONFIG.lights
	here.lantern = CONFIG.lantern
	_yard = HubYard.new()
	_world.add_child(_yard)
	_yard.build(here, _mirror.get_texture(), HubYard.STREET)


func _tell_light() -> void:
	# Tornando su trema appena, come una lampadina stanca.
	var shaken: float = _blink * (1.0 - 0.18 * sin(_blink * 40.0) * (1.0 - _blink))
	_picture.set_shader_parameter(&"lamp", _light * shaken)


func _turn_round(delta: float) -> void:
	var shot: WardrobeShot = CONFIG.shots[_row]
	_still += delta
	if shot.spins and _still > CONFIG.spin_after:
		_spin += CONFIG.spin_speed * delta
		if _spin >= 360.0:
			_spin = 0.0
			_still = 0.0
	_tamer.face(_way(shot.turn + _spin))
	_tamer.look_to(_camera.global_position if absf(wrapf(_spin, -180.0, 180.0)) < LOOKS_WITHIN else Vector3.INF)


func _pose(at_once: bool) -> void:
	var shot: WardrobeShot = CONFIG.shots[_row]
	_tamer.act(shot.pose, 0.0)
	if at_once:
		_tamer.face_now(_way(shot.turn))


func _aim() -> void:
	var look: Basis = _path.basis()
	_camera.fov = _path.fov()
	_camera.basis = look
	_camera.position = _place() + _path.eye()


# L'inquadratura di una lama col pezzo che si guarda al suo posto.
func _framed(row: int) -> WardrobeShot:
	return WardrobeFraming.fitted(CONFIG.shots[row], row, pieces(), _tamer, CONFIG.room)


# Cambiato quello che ha addosso, la telecamera si aggiusta; se era in viaggio ci arriva quando doveva.
func _refit() -> void:
	if not is_running():
		return
	var shot: WardrobeShot = _framed(_row)
	var rest: float = _path.left() / shot.travel
	shot.travel = maxf(_path.left(), CONFIG.refit_seconds)
	shot.side = 0
	shot.rise *= rest
	shot.apart = lerpf(1.0, shot.apart, rest)
	_path.go(shot)
