class_name LoadingScreen
extends CanvasLayer
## La schermata di caricamento, una per tutti i passaggi fra scene: lo stesso tramonto del titolo, un
## mostro che corre verso il sole (quanto gli manca è quanto manca) e un consiglio. Sta alla radice, così
## resta mentre le scene si danno il cambio sotto di lei. Legge la scena in sottofondo, la monta col gioco
## in pausa, aspetta che i suoi disegni siano pronti (ShaderWarmup) e se ne va.
## Si usa con LoadingScreen.travel(questo_nodo, scena, nome). Numeri: data/config/loading.tres.

const SCENE: String = "res://scenes/loading_screen.tscn"
const LAYER: int = 200
const OCHRE: Color = Color(0.878, 0.541, 0.133)

@export var config: LoadingConfig

@onready var _root: Control = $Root
@onready var _backdrop: DuskBackdrop = $Root/Backdrop
@onready var _page: LoadingPage = $Root/Page
@onready var _sounds: SoundSystem = $Sounds

# Quella aperta adesso (una alla volta), e le scene lette in anticipo.
static var _open: LoadingScreen
static var _asked: PackedStringArray = PackedStringArray()

var _path: String = ""
var _place: String = ""
var _is_ready_made: bool = false
var _runner: TextureRect
var _bones: BonesView
var _runner_rig: String = ""
var _runner_asked: bool = false
# Quanta strada si è fatta davvero, e quanta se ne vede; quanto si vedono mostro e scritte, e da quando.
var _done: float = 0.0
var _shown: float = 0.0
var _words: float = 0.0
var _words_age: float = 0.0
var _says: bool = false
var _is_covered: bool = false
var _age: float = 0.0


## Lascia la scena di adesso e apre path, coprendo il passaggio. place = come si chiama, da scrivere.
static func travel(from: Node, path: String, place: String = "") -> void:
	if path.is_empty() or is_instance_valid(_open):
		return
	var tree: SceneTree = from.get_tree()
	var screen: LoadingScreen = (load(SCENE) as PackedScene).instantiate() as LoadingScreen
	screen._path = path
	screen._place = place
	_open = screen
	# Da qui la scena di prima è ferma: nessun tasto le arriva più.
	tree.paused = true
	tree.root.add_child(screen)


## Comincia a leggere una scena in sottofondo: quando la si apre è già pronta, o quasi.
static func prepare(path: String) -> void:
	if _is_blind() or _asked.has(path) or is_instance_valid(_open) and _open._path == path:
		return
	if ResourceLoader.load_threaded_request(path) == OK:
		_asked.append(path)


static func is_traveling() -> bool:
	return is_instance_valid(_open)


## Se path è già tutta letta.
static func is_prepared(path: String) -> bool:
	return _asked.has(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED


# Senza schermo (le prove) si legge tutto d'un colpo: a passo fisso i fotogrammi corrono più del disco.
static func _is_blind() -> bool:
	return DisplayServer.get_name() == "headless" and not OS.get_cmdline_user_args().has("--slow-loading")


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.modulate.a = 0.0
	_page.config = config
	_page.tell(_place, config.tips[randi() % config.tips.size()] if not config.tips.is_empty() else "")
	_is_ready_made = is_prepared(_path)
	_says = not _is_ready_made
	_runner_rig = LastPlayed.runner if LastPlayed.runner != "" else config.runners[randi() % config.runners.size()]
	_runner = DuskBackdrop.figure(null)
	_runner.visible = false
	(_runner.material as ShaderMaterial).set_shader_parameter(&"lit", config.runner_light)
	_root.add_child(_runner)
	_root.move_child(_runner, _page.get_index())
	_run()


func _process(delta: float) -> void:
	_age += delta
	_root.modulate.a = minf(_root.modulate.a, 1.0)
	if not _says and _age >= config.late_seconds:
		_says = true
	# Prima lo schermo si copre: le sagome, ferme, combaciano con quelle del titolo.
	if _says and _is_covered:
		_words = move_toward(_words, 1.0, delta / config.words_in)
		_words_age += delta
		_backdrop.scrolled += config.scroll * delta * _words
		_backdrop.place_props()
	_shown = move_toward(_shown, _done, clampf((_done - _shown) * 6.0, 0.06, config.pace) * delta)
	_page.show_share(runner_x(), _words)
	_move_runner(delta)


# --- Il passaggio --------------------------------------------------------------------------

func _run() -> void:
	await _fade(1.0, config.cover_seconds)
	_is_covered = true
	# Coperto del tutto, il mondo di sotto non serve disegnarlo.
	get_viewport().disable_3d = true
	var packed: PackedScene = await _read()
	if packed == null:
		push_error("Non si carica %s" % _path)
		await _give_back()
		return
	_done = config.read_share
	await get_tree().process_frame
	if get_tree().change_scene_to_packed(packed) != OK:
		await _give_back()
		return
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path != _path:
		await get_tree().process_frame
	# In cima a tutto, anche dopo la scena nuova.
	get_tree().root.move_child(self, -1)
	get_viewport().disable_3d = false
	_done = config.build_share
	await get_tree().process_frame
	await _warm_up()
	_done = 1.0
	while _says and (_shown < 0.995 or _words_age < config.least_seconds):
		await get_tree().process_frame
	await _give_back()


func _read() -> PackedScene:
	if _is_blind():
		return load(_path) as PackedScene
	if not _asked.has(_path) and ResourceLoader.load_threaded_request(_path) != OK:
		return null
	_asked.erase(_path)
	var told: Array = []
	while true:
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(_path, told)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			return ResourceLoader.load_threaded_get(_path) as PackedScene
		if status != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return null
		_done = maxf(_done, minf(float(told[0]) / config.read_top, 1.0) * config.read_share)
		await get_tree().process_frame
	return null


# La scena nuova prepara i suoi disegni qui sotto, invece che alla prima mossa.
func _warm_up() -> void:
	var warmup: ShaderWarmup = get_tree().current_scene.get_node_or_null(^"ShaderWarmup") as ShaderWarmup
	if warmup == null or DisplayServer.get_name() == "headless":
		return
	warmup.hurry(config.warm_each)
	warmup.progressed.connect(func(share: float) -> void: _done = lerpf(config.build_share, 1.0, share))
	var since: float = _age
	while is_instance_valid(warmup) and not warmup.is_queued_for_deletion() and _age - since < config.longest_warm:
		await get_tree().process_frame


# Il gioco riparte, e la schermata si scioglie.
func _give_back() -> void:
	get_viewport().disable_3d = false
	get_tree().paused = false
	_sounds.pass_music(config.leave_seconds)
	await get_tree().process_frame
	await get_tree().process_frame
	_open = null
	await _fade(0.0, config.leave_seconds)
	visible = false
	set_process(false)
	if _bones != null:
		_bones.hold(false)
	await _drop_the_rest()
	queue_free()


# Una scena letta in anticipo e non aperta resterebbe in memoria: si aspetta che finisca e si lascia andare.
func _drop_the_rest() -> void:
	while not _asked.is_empty() and not get_tree().current_scene is TitleScreen:
		for path: String in _asked.duplicate():
			if is_instance_valid(_open) and _open._path == path:
				continue
			if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				_asked.erase(path)
				ResourceLoader.load_threaded_get(path)
		await get_tree().process_frame


func _fade(to: float, seconds: float) -> void:
	while not is_equal_approx(_root.modulate.a, to):
		await get_tree().process_frame
		# Un fotogramma lunghissimo (il montaggio) non deve far saltare la dissolvenza.
		_root.modulate.a = move_toward(_root.modulate.a, to, minf(get_process_delta_time(), 0.05) / maxf(seconds, 0.01))


# --- Chi corre -----------------------------------------------------------------------------

func _move_runner(delta: float) -> void:
	if _bones == null:
		_call_runner()
		return
	_runner.visible = _words > 0.0
	_runner.modulate.a = _words
	_bones.hold(_runner.visible)
	_bones.advance(minf(delta, 0.05))
	_backdrop.put(_runner, Vector3(runner_x(), _backdrop.config.ground + config.feet, config.tall), BonesView.ROOM, BonesView.UNDER / BonesView.ROOM)


# Il suo scheletro si legge in sottofondo anche lui.
func _call_runner() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var rig: RigData
	if ResourceLoader.has_cached(_runner_rig):
		rig = load(_runner_rig) as RigData
	elif not _runner_asked:
		_runner_asked = ResourceLoader.load_threaded_request(_runner_rig) == OK
	elif ResourceLoader.load_threaded_get_status(_runner_rig) == ResourceLoader.THREAD_LOAD_LOADED:
		rig = ResourceLoader.load_threaded_get(_runner_rig) as RigData
	if rig == null:
		return
	_bones = BonesView.new()
	add_child(_bones)
	_bones.setup(rig, 0.0)
	_bones.run_right()
	_bones.fit(config.tall)
	_runner.texture = _bones.get_texture()


## Dov'è il mostro, sullo schermo: la barra è lui.
func runner_x() -> float:
	return lerpf(config.from_x, config.to_x, _shown)


# --- Per le prove --------------------------------------------------------------------------

func done() -> float:
	return _done


func shown() -> float:
	return _shown


func page() -> LoadingPage:
	return _page


func says() -> bool:
	return _says
