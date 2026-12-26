class_name ZonesFogView
extends Node
## La nebbia della brughiera, da vedere (evento "Nebbia", pezzo D2): un velo sotto l'interfaccia
## che lascia chiaro solo attorno al domatore. Solo disegno: cosa cambia lo dicono ZonesEvents e
## chi lo ascolta.

@export var terrain: TerrainData
@export var fog_shader: Shader

const LAYER: int = 2
## In quanti secondi veri scende e si alza; quanto è già salita alla fine della chiamata.
const FADE_SECONDS: float = 2.5
const CALLING_SHARE: float = 0.35
## Nel Focus si dirada: si deve poter mirare.
const FOCUS_SHARE: float = 0.5
const FOCUS_SECONDS: float = 0.3

var _veil: ColorRect
var _paint: ShaderMaterial = ShaderMaterial.new()
var _tamer: Vector3 = Vector3.ZERO
var _on: bool = false
var _calling: float = 0.0
var _share: float = 0.0
var _thin: float = 1.0
var _focus: bool = false
var _clock: float = 0.0
var _sim_speed: float = 1.0


func _ready() -> void:
	var sheet: CanvasLayer = CanvasLayer.new()
	sheet.layer = LAYER
	add_child(sheet)
	_paint.shader = fog_shader
	_veil = ColorRect.new()
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.material = _paint
	_veil.visible = false
	sheet.add_child(_veil)


func _process(delta: float) -> void:
	_clock += delta * _sim_speed
	_share = move_toward(_share, 1.0 if _on else _calling, delta / FADE_SECONDS)
	_thin = move_toward(_thin, FOCUS_SHARE if _focus else 1.0, delta / FOCUS_SECONDS)
	_veil.visible = _share > 0.0
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not _veil.visible or camera == null:
		return
	var screen: Vector2 = get_viewport().get_visible_rect().size
	_paint.set_shader_parameter(&"eye", camera.global_position)
	var spots: Dictionary[StringName, Vector2] = {&"corner_a": Vector2.ZERO, &"corner_b": Vector2(screen.x, 0.0), &"corner_c": Vector2(0.0, screen.y), &"corner_d": screen}
	for corner: StringName in spots:
		# Allungate fino allo stesso piano davanti alla camera: solo così fra un angolo e l'altro si va dritti.
		var way: Vector3 = camera.project_ray_normal(spots[corner])
		_paint.set_shader_parameter(corner, way / way.dot(-camera.global_basis.z))
	_paint.set_shader_parameter(&"tamer", _tamer)
	_paint.set_shader_parameter(&"clock", _clock)
	_paint.set_shader_parameter(&"strength", _share * _thin)


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = TerrainData.ground(terrain, Vector2(at.x, at.z))


func on_focus_changed(active: bool) -> void:
	_focus = active


func on_fog_changed(active: bool) -> void:
	_on = active


## Mentre sta per scendere si vede già salire.
func on_event_shown(show: ZonesEvents.Show) -> void:
	_calling = 0.0
	if show != null and show.event.kind == ZonesEventData.Kind.FOG and show.phase == ZonesEvents.Phase.CALLING:
		_calling = CALLING_SHARE * clampf(1.0 - show.left / show.total, 0.0, 1.0)


## Quanta ce n'è (0-1), per le prove.
func share() -> float:
	return _share


## Da collegare al segnale light_changed di ZonesDay: la nebbia prende la luce dell'ora.
func on_light_changed(look: ZonesHourData) -> void:
	_paint.set_shader_parameter(&"day_tint", Vector3(look.tint.r, look.tint.g, look.tint.b))
