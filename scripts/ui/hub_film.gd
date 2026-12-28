class_name HubFilm
extends TextureRect
## Una scena girata in un posto dell'hub, dietro una schermata (chiesto da Davide il 2026-12-28: "un taglio molto
## più cinematografico"): un mondo a parte col domatore, l'acqua che riflette, il filtro, e una ripresa sola
## (LakeCamera), che disegna solo mentre la schermata è aperta. La estendono la sartoria del guardaroba
## (WardrobeStage) e gli habitat di chi ti segue (HabitatStage, senza domatore e con una camera sua), che dicono
## quale posto, quali inquadrature e chi c'è.
## Tempo reale.

const HUB: HubConfig = preload("res://data/config/hub.tres")
const FILTER: PackedScene = preload("res://scenes/hd2d_filter.tscn")
const FILTER_LOOK: Hd2dConfig = preload("res://data/config/hub_hd2d.tres")
const MODEL: PackedScene = preload("res://scenes/tamer_model.tscn")
const PICTURE: Shader = preload("res://shaders/wardrobe_scene.gdshader")
const FRAME: Vector2 = Vector2(1920.0, 1080.0)
const FAR_AWAY: float = 260.0
const NEAR: float = 0.06
## Il primo fotogramma prepara i disegni e può durare: il viaggio non deve saltarne un pezzo.
const LONGEST_STEP: float = 0.05

var _world: SubViewport = SubViewport.new()
var _mirror: HubMirror = HubMirror.new()
var _camera: Camera3D = Camera3D.new()
var _path: LakeCamera = LakeCamera.new()
var _tamer: TamerModel
var _picture: ShaderMaterial = ShaderMaterial.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.shader = PICTURE
	material = _picture


func _ready() -> void:
	_world.own_world_3d = true
	_world.msaa_3d = Viewport.MSAA_4X
	_world.positional_shadow_atlas_size = 4096
	_world.size = Vector2i(FRAME)
	add_child(_world)
	if _has_tamer():
		_tamer = MODEL.instantiate() as TamerModel
		_world.add_child(_tamer)
		_tamer.position = _place()
		_tamer.shade(&"ground_height", _tamer.position.y + 0.03)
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
	_set_running(false)


func _exit_tree() -> void:
	_set_running(false)


func is_running() -> bool:
	return is_processing()


func stop() -> void:
	_set_running(false)


## Per le prove.
func model() -> TamerModel:
	return _tamer


func camera() -> Camera3D:
	return _camera


func is_going() -> bool:
	return _path.is_going()


## Dove finisce sullo schermo un punto contato dai piedi del domatore.
func seen(point: Vector3) -> Vector2:
	return _camera.unproject_position(_place() + point) * FRAME / Vector2(_world.size)


## Se nella scena c'è anche lui.
func _has_tamer() -> bool:
	return true


## Dove sta il domatore: le inquadrature si contano da lì.
func _place() -> Vector3:
	return Vector3.ZERO


## La luce di quel posto addosso a lui.
func _light_tamer(tones: HubTones, rim: Color, from: Vector3) -> void:
	for pair: Array in [[&"tone_dark", tones.dark], [&"tone_middle", tones.middle], [&"tone_light", tones.light], [&"rim_color", rim], [&"rim_strength", tones.rim_strength], [&"light_from", from]]:
		_tamer.paint(pair[0], pair[1])


## Verso dove guardare per essere voltato di tanti gradi (0 = verso chi guarda da sud).
static func _way(degrees: float) -> Vector2:
	return Vector2.from_angle(PI * 0.5 - deg_to_rad(degrees))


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
