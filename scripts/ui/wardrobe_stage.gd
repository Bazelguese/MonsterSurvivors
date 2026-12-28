class_name WardrobeStage
extends TextureRect
## Dove ci si veste: la sartoria nella via delle botteghe, dietro la porta della cabina (HubYard), col domatore
## davanti (chiesto da Davide il 2026-12-28: "un taglio molto più cinematografico"). Una ripresa sola: la
## telecamera arriva dal fondo della via e poi gira attorno a lui, un'inquadratura per lama (WardrobeShot). Un
## mondo a parte, che disegna solo mentre il guardaroba è aperto; i modelli si leggono in sottofondo (prepare) e
## finché non ci sono è buio. Non decide niente: cosa indossa e quale lama glielo dice WardrobeScreen. Tempo reale.

const CONFIG: WardrobeStageConfig = preload("res://data/config/wardrobe_stage.tres")
const HUB: HubConfig = preload("res://data/config/hub.tres")
const FILTER: PackedScene = preload("res://scenes/hd2d_filter.tscn")
const FILTER_LOOK: Hd2dConfig = preload("res://data/config/hub_hd2d.tres")
const MODEL: PackedScene = preload("res://scenes/tamer_model.tscn")
const PICTURE: Shader = preload("res://shaders/wardrobe_scene.gdshader")
const FRAME: Vector2 = Vector2(1920.0, 1080.0)
const FAR_AWAY: float = 260.0
const NEAR: float = 0.06
## Oltre questi gradi di spalle non prova più a guardare chi lo guarda.
const LOOKS_WITHIN: float = 70.0
const LONGEST_STEP: float = 0.05

var _world: SubViewport = SubViewport.new()
var _mirror: HubMirror = HubMirror.new()
var _camera: Camera3D = Camera3D.new()
var _path: LakeCamera = LakeCamera.new()
var _tamer: TamerModel
var _yard: HubYard
var _picture: ShaderMaterial = ShaderMaterial.new()
var _is_asked: bool = false
var _was_seen: bool = false
var _row: int = 0
# Il giro su sé stesso: quanto è voltato in più, e da quanto sta fermo.
var _spin: float = 0.0
var _still: float = 0.0
# Quanto la telecamera è tirata indietro per il cappello, e di quanto è più alto del solito
var _hat: float = 0.0
# (con quello che spunta dalla schiena, e solo la testa).
var _hat_goal: Vector2 = Vector2.ZERO
var _blink: float = 1.0
var _since_blink: float = INF
var _light: float = 0.0
var _worn: TamerLook
var _class: ClassData


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.shader = PICTURE
	_picture.set_shader_parameter(&"shade", CONFIG.shade)
	material = _picture


func _ready() -> void:
	_world.own_world_3d = true
	_world.msaa_3d = Viewport.MSAA_4X
	_world.positional_shadow_atlas_size = 4096
	_world.size = Vector2i(FRAME)
	add_child(_world)
	_tamer = MODEL.instantiate() as TamerModel
	_world.add_child(_tamer)
	_tamer.position = _place()
	_tamer.shade(&"ground_height", 0.03)
	_tamer.set_feet_light(Color.TRANSPARENT, 0.0, 0.0)
	_camera.far = FAR_AWAY
	_camera.near = NEAR
	_world.add_child(_camera)
	_camera.current = true
	_world.add_child(_mirror)
	_mirror.setup(_world.find_world_3d(), FAR_AWAY)
	var filter: Hd2dFilter = FILTER.instantiate() as Hd2dFilter
	filter.config = FILTER_LOOK
	_world.add_child(filter)
	texture = _world.get_texture()
	_path.cut_to(CONFIG.arrival)
	_set_running(false)


func _exit_tree() -> void:
	_set_running(false)


## Comincia a leggere la via in sottofondo: da chiamare appena il guardaroba è a un passo.
func prepare() -> void:
	if _is_asked:
		return
	_is_asked = true
	for file: String in HubYard.files(HubYard.STREET):
		ResourceLoader.load_threaded_request(file)


## Si apre su questa lama. La prima volta la telecamera arriva dal fondo della via.
func open(row: int) -> void:
	prepare()
	_world.size = _sharp_size()
	_row = row
	_spin = 0.0
	_still = 0.0
	_light = 0.0
	_blink = 1.0
	_path.cut_to(CONFIG.shots[row] if _was_seen else CONFIG.arrival)
	if not _was_seen:
		var long: WardrobeShot = CONFIG.shots[row].duplicate() as WardrobeShot
		long.travel = CONFIG.arrival_seconds
		_path.go(long)
	_pose(true)
	_set_running(true)


func stop() -> void:
	_set_running(false)


## La partita comincia: la via non serve più, e la memoria torna libera.
func forget() -> void:
	stop()
	if _yard != null:
		_yard.queue_free()
		_yard = null
	elif _is_asked:
		# Letta ma mai usata: chi legge in sottofondo la tiene finché non gliela si chiede.
		while not _is_read():
			await get_tree().process_frame
		for file: String in HubYard.files(HubYard.STREET):
			ResourceLoader.load_threaded_get(file)
	_is_asked = false


func is_running() -> bool:
	return is_processing()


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
	_path.go(CONFIG.shots[row])
	_pose(false)


## Vestito così; tones = i colori del set. Se cambia qualcosa la lampadina manca un colpo.
func dress(look: TamerLook, tamer_class: ClassData, tones: EnamelTones) -> void:
	var rim: Color = CONFIG.tones.rim.lerp(tones.tones[3], CONFIG.rim_of_set)
	if _worn != null and _worn.is_same(look) and _class == tamer_class:
		return
	var is_first: bool = _worn == null
	_worn = look.copy()
	_class = tamer_class
	_tamer.wear_look(look, tamer_class)
	# Vestito di nuovo comincia da fermo: la posa va richiesta.
	_tamer.act(&"", 0.0)
	_tamer.act(CONFIG.shots[_row].pose, 0.0)
	for pair: Array in [[&"tone_dark", CONFIG.tones.dark], [&"tone_middle", CONFIG.tones.middle], [&"tone_light", CONFIG.tones.light], [&"rim_color", rim], [&"rim_strength", CONFIG.tones.rim_strength], [&"light_from", CONFIG.light_from]]:
		_tamer.paint(pair[0], pair[1])
	var pieces: Array[TamerPieceData] = look.pieces(tamer_class, _tamer.wardrobe)
	var head: float = TamerView.top_of(pieces, [TamerPieceData.Slot.HEAD])
	var back: float = TamerView.top_of(pieces, [TamerPieceData.Slot.DRESS])
	_hat_goal = Vector2(maxf(maxf(head, back) - CONFIG.hat_from, 0.0), maxf(head - CONFIG.hat_from, 0.0))
	if is_first:
		_hat = _hat_wanted()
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
	# Il primo fotogramma prepara i disegni e può durare: il viaggio non deve saltarne un pezzo.
	delta = minf(delta, LONGEST_STEP)
	_was_seen = true
	_light = minf(_light + delta / CONFIG.fade_seconds, 1.0)
	_since_blink += delta
	_blink = minf(_blink + delta * (1.0 - CONFIG.blink_low) / CONFIG.blink_seconds, 1.0)
	_tell_light()
	_turn_round(delta)
	_path.advance(delta)
	_hat = lerpf(_hat, _hat_wanted(), 1.0 - exp(-delta / CONFIG.hat_seconds))
	_aim()
	_yard.live(delta, _tamer.position)
	_mirror.follow(_camera, Vector2(_world.size), HUB.mirror_share)


# --- Per le prove -------------------------------------------------------------------------------

func model() -> TamerModel:
	return _tamer


func camera() -> Camera3D:
	return _camera


func yard() -> HubYard:
	return _yard


## Di quanti gradi è voltato rispetto all'inquadratura.
func spun() -> float:
	return _spin


func is_going() -> bool:
	return _path.is_going()


func worn() -> TamerLook:
	return _worn


## Dove finisce sullo schermo un punto contato dai suoi piedi.
func seen(point: Vector3) -> Vector2:
	return _camera.unproject_position(_place() + point) * FRAME / Vector2(_world.size)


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
	_camera.position = _place() + _path.eye() + look.z * _hat + Vector3.UP * _hat * CONFIG.hat_lift


static func _way(degrees: float) -> Vector2:
	return Vector2.from_angle(PI * 0.5 - deg_to_rad(degrees))


func _hat_wanted() -> float:
	var shot: WardrobeShot = CONFIG.shots[_row]
	return (_hat_goal.y if shot.only_head else _hat_goal.x) * shot.hat_room


func _sharp_size() -> Vector2i:
	var window: Vector2 = Vector2(get_window().size)
	return Vector2i(FRAME * clampf(minf(window.x / FRAME.x, window.y / FRAME.y), 0.5, 1.0))


func _set_running(on: bool) -> void:
	set_process(on)
	_world.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	for one: SubViewport in [_world, _mirror]:
		one.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if is_inside_tree():
		get_viewport().disable_3d = on
