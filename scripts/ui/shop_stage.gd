class_name ShopStage
extends HubFilm
## Dove si sceglie con chi partire: la via delle botteghe (HubYard). Una ripresa sola: si arriva dal fondo della via
## alla bottega con l'insegna della zampa, quella con lo schedario; scelto il mostro si prosegue fino alla sartoria,
## dove c'è il domatore e lui gli corre accanto. Un mondo a parte, che disegna solo mentre la schermata è aperta; i
## modelli si leggono in sottofondo e finché non ci sono dietro le scritte è buio. Senza schermo non si leggono.
## Non decide niente: va dove dice FirstState. Tempo reale.

## Quanto ci mette chi arriva di corsa, e quanto saltella.
const HOP: float = 20.0
const HOPS: float = 16.0

# La prima volta si arriva dal fondo della via; poi si è già lì.
static var _was_seen: bool = false

@export var config: FirstScreenConfig

var _yard: HubYard
var _shelf: BonesShelf
var _is_asked: bool = false
var _is_resting: bool = true
var _has_arrived: bool = false
var _state: FirstState
var _step: FirstState.Step = FirstState.Step.WHO
var _light: float = 0.0
var _shade: float = 0.0
var _worn: TamerLook
var _class: ClassData
## Chi parte, accanto al domatore, e da quanto sta arrivando.
var _mates: Array[TextureRect] = []
var _run: float = 0.0


func setup(shelf: BonesShelf) -> void:
	_shelf = shelf


func _ready() -> void:
	super()
	_picture.set_shader_parameter(&"shade", 0.0)
	_path.cut_to(config.shots[FirstState.Step.WHO])
	_tell_light()


## Comincia a leggere la via in sottofondo.
func prepare() -> void:
	if _is_asked or DisplayServer.get_name() == "headless":
		return
	_is_asked = true
	for file: String in HubYard.files(HubYard.STREET):
		ResourceLoader.load_threaded_request(file)


## Quanto manca alle scritte, da quando si apre: la prima volta si guarda il posto, se c'è già.
func words_after() -> float:
	return 0.0 if _was_seen or not _is_asked else config.words_after


func show_state(state: FirstState, at_once: bool = false) -> void:
	_state = state
	if _is_resting:
		_is_resting = false
		prepare()
		_world.size = _sharp_size()
		_light = 0.0 if at_once else 1.0
		_set_running(true)
	if at_once:
		_step = state.step
		_path.cut_to(config.shots[state.step])
		_run = 1.0
	elif state.step != _step:
		_step = state.step
		_path.go(config.shots[state.step])
		_run = 0.0
	if state.step == FirstState.Step.CLASS:
		_dress(state)


## Coperta dal guardaroba, o non ancora aperta: niente si disegna.
func rest() -> void:
	_is_resting = true
	_shelf.rest()
	_set_running(false)


## Si comincia a giocare: la via e le ossa non servono più, e la memoria torna libera.
func close() -> void:
	rest()
	_shelf.clear()
	if _yard != null:
		_yard.queue_free()
		_yard = null
	elif _is_asked:
		# Letta ma mai usata: chi legge in sottofondo la tiene finché non gliela si chiede.
		var frames: SceneTree = Engine.get_main_loop() as SceneTree
		while not _is_read():
			await frames.process_frame
		for file: String in HubYard.files(HubYard.STREET):
			ResourceLoader.load_threaded_get(file)
	_is_asked = false


## Da dove guarda adesso, per chi continua la ripresa (il guardaroba, che è nello stesso posto).
func view_now() -> LakeShot:
	var shot: LakeShot = LakeShot.new()
	shot.eye_from = _path.eye()
	shot.eye_to = shot.eye_from
	shot.look_from = shot.eye_from - _path.basis().z * 3.0
	shot.look_to = shot.look_from
	shot.fov_from = _path.fov()
	shot.fov_to = shot.fov_from
	return shot


# --- Per le prove -----------------------------------------------------------------------------

func yard() -> HubYard:
	return _yard


func worn() -> TamerLook:
	return _worn


func mates() -> Array[TextureRect]:
	return _mates


# --- Dentro -----------------------------------------------------------------------------------

func _place() -> Vector3:
	return Vector3(WardrobeStage.CONFIG.place.x, 0.0, WardrobeStage.CONFIG.place.y)


func _is_read() -> bool:
	return Array(HubYard.files(HubYard.STREET)).all(func(file: String) -> bool: return ResourceLoader.load_threaded_get_status(file) != ResourceLoader.THREAD_LOAD_IN_PROGRESS)


func _raise() -> void:
	var here: HubConfig = HUB.duplicate() as HubConfig
	here.lantern = WardrobeStage.CONFIG.lantern
	_yard = HubYard.new()
	_world.add_child(_yard)
	_yard.build(here, _mirror.get_texture(), HubYard.STREET)


func _process(delta: float) -> void:
	delta = minf(delta, LONGEST_STEP)
	if _state == null:
		return
	if _yard == null and _is_asked and _is_read():
		_raise()
		if not _was_seen and _step == FirstState.Step.WHO:
			_path.cut_to(config.arrival)
			_path.go(config.shots[FirstState.Step.WHO])
		_was_seen = true
		_light = 0.0
	if _yard != null:
		_light = minf(_light + delta / config.fade_seconds, 1.0)
	# Dietro lo schedario è più scuro, perché si legga; dal domatore no.
	_shade = move_toward(_shade, config.shades[_step] if _has_arrived else 0.0, delta / config.enter_seconds)
	_picture.set_shader_parameter(&"shade", _shade)
	_tell_light()
	_path.advance(delta)
	_camera.fov = _path.fov()
	_camera.basis = _path.basis()
	_camera.position = _place() + _path.eye()
	if _yard != null:
		_yard.live(delta, _tamer.position)
		_mirror.follow(_camera, Vector2(_world.size), HUB.mirror_share)
	_tamer.look_to(_camera.global_position)
	_show_mates(delta)


## Le scritte stanno entrando: da adesso dietro può scurirsi.
func darken() -> void:
	_has_arrived = true


func _tell_light() -> void:
	_picture.set_shader_parameter(&"lamp", _light if _yard != null else 0.0)


func _dress(state: FirstState) -> void:
	if _worn != null and _worn.is_same(state.look) and _class == state.tamer_class() and _worn.own_scarf == state.look.own_scarf:
		return
	_worn = state.look.copy()
	_class = state.tamer_class()
	_tamer.wear_look(_worn, _class)
	_tamer.act(&"", 0.0)
	_tamer.act(&"idle", 0.0)
	_tamer.face_now(HubFilm._way(config.tamer_turn))
	_light_tamer(WardrobeStage.CONFIG.tones, WardrobeStage.CONFIG.tones.rim, WardrobeStage.CONFIG.light_from)


# Chi parte corre accanto al domatore, quando la telecamera è quasi lì.
func _show_mates(delta: float) -> void:
	var is_here: bool = _step == FirstState.Step.CLASS and (not _path.is_going() or _path.left() < config.mate_early) and _yard != null
	_run = minf(_run + delta / config.mate_seconds, 1.0) if is_here else _run
	var count: int = _state.team.size() if is_here else 0
	while _mates.size() < count:
		var picture: TextureRect = TextureRect.new()
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.mouse_filter = MOUSE_FILTER_IGNORE
		picture.modulate = config.mate_tint
		add_child(picture)
		_mates.append(picture)
	for k: int in _mates.size():
		_mates[k].visible = k < count
	# I più lontani prima, così i vicini gli stanno davanti.
	var order: Array = range(count)
	order.sort_custom(func(a: int, b: int) -> bool: return config.mate_places[a].z < config.mate_places[b].z)
	for k: int in order:
		_mates[k].move_to_front()
		var data: MonsterData = _state.monsters[_state.team[k]]
		var place: Vector3 = config.mate_places[k]
		var feet: Vector2 = seen(place)
		var tall: float = (feet - seen(place + Vector3.UP)).length() * data.stages[0].sprite_size * (config.mate_share if count == 1 else config.mates_share)
		var share: float = 1.0 - pow(1.0 - clampf(_run * 1.4 - k * 0.13, 0.0, 1.0), 3.0)
		feet += Vector2(config.mate_from * (1.0 - share), -absf(sin(share * HOPS)) * HOP * (1.0 - share))
		_shelf.show(_mates[k], data, feet, tall, delta)
