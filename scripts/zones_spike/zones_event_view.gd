class_name ZonesEventView
extends Node3D
## Nel mondo, gli eventi della brughiera (pezzi C6 e C9): una colonna di luce dove succede (il
## filone la accorcia mentre si svuota); un muro basso di luce attorno al campo della grande
## carica e a dove si resiste all'assalto; il viandante; la luce rossa della luna.

@export var config: ZonesConfig
@export var terrain: TerrainData
@export var material: ShaderMaterial
@export var trader_picture: Texture2D

const THIN: float = 0.3
const RADIUS: float = 1.6
const HEIGHT: float = 16.0
const RING_STEPS: int = 160
const RING_HEIGHT: float = 3.2
const RING_STRENGTH: float = 0.55
const GROW_SECONDS: float = 0.5
## Il viandante: quanto è alto, e quanto dondola respirando.
const TRADER_SIZE: float = 2.7
const TRADER_BREATH: float = 0.03
## La luna rossa: lo schermo si moltiplica per questo colore, sotto l'interfaccia.
const MOON_TINT: Color = Color(1.0, 0.6, 0.56)
const MOON_LAYER: int = 2
const MOON_SECONDS: float = 1.5

var _pillar: MeshInstance3D
var _ring: MeshInstance3D
var _pillar_on: bool = false
var _ring_on: bool = false
var _pillar_strength: float = 0.0
var _ring_strength: float = 0.0
var _at: Vector2 = Vector2.INF
var _clock: float = 0.0
var _sim_speed: float = 1.0
var _share: float = 1.0
var _radius: float = 0.0
var _trader: Sprite3D
var _shadow: MeshInstance3D
var _trader_on: bool = false
var _tilt: float = 45.0
var _turn: float = 0.0
var _veil: ColorRect
var _moon: bool = false
var _moon_share: float = 0.0


func _ready() -> void:
	var shape: CylinderMesh = CylinderMesh.new()
	shape.top_radius = RADIUS
	shape.bottom_radius = RADIUS
	shape.height = HEIGHT
	shape.cap_top = false
	shape.cap_bottom = false
	_pillar = _new_light(shape)
	_ring = _new_light(null)
	_trader = Sprite3D.new()
	_trader.texture = trader_picture
	_trader.pixel_size = TRADER_SIZE / trader_picture.get_height()
	_trader.shaded = false
	_trader.visible = false
	add_child(_trader)
	_shadow = _new_shadow()
	_veil = ColorRect.new()
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.material = CanvasItemMaterial.new()
	(_veil.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	_veil.visible = false
	var sheet: CanvasLayer = CanvasLayer.new()
	sheet.layer = MOON_LAYER
	sheet.add_child(_veil)
	add_child(sheet)


func _new_shadow() -> MeshInstance3D:
	var stain: MeshInstance3D = MeshInstance3D.new()
	var shape: CylinderMesh = CylinderMesh.new()
	shape.top_radius = TRADER_SIZE * 0.32
	shape.bottom_radius = shape.top_radius
	shape.height = 0.02
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(0.0, 0.0, 0.03, 0.42)
	stain.mesh = shape
	stain.material_override = paint
	stain.visible = false
	add_child(stain)
	return stain


func _new_light(shape: Mesh) -> MeshInstance3D:
	var light: MeshInstance3D = MeshInstance3D.new()
	light.mesh = shape
	light.material_override = material.duplicate()
	light.visible = false
	add_child(light)
	return light


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_tilt_changed(tilt_degrees: float) -> void:
	_tilt = tilt_degrees


func on_turn_changed(turn_degrees: float) -> void:
	_turn = turn_degrees


func on_moon_changed(active: bool) -> void:
	_moon = active


func on_event_shown(show: ZonesEvents.Show) -> void:
	var running: bool = show != null and show.phase == ZonesEvents.Phase.RUNNING
	var is_place: bool = show != null and show.event.has_place()
	if is_place and show.event.kind == ZonesEventData.Kind.WAR and show.phase == ZonesEvents.Phase.RUNNING:
		is_place = false  # ci sono i due eserciti
	if is_place and show.event.kind == ZonesEventData.Kind.STORM and show.home == null:
		is_place = false  # le nuvole sono sul domatore
	if is_place and running and ((show.event.kind == ZonesEventData.Kind.RARE and show.passed) or (show.event.kind == ZonesEventData.Kind.THIEVES and not show.robbed)):
		is_place = false  # ci sono le impronte; i ladri arrivano da soli
	if show != null and show.event.kind == ZonesEventData.Kind.VISIT:
		is_place = false  # è lui che si vede
	if show != null and (show.event.kind == ZonesEventData.Kind.WISPS or (running and show.event.kind in [ZonesEventData.Kind.STAR, ZonesEventData.Kind.CHALLENGE, ZonesEventData.Kind.LAST_NIGHT])):
		is_place = false  # si vedono le luci, l'ombra, il cerchio
	var charging: bool = is_place and show.event.kind == ZonesEventData.Kind.CHARGE
	var holding: bool = running and show.event.kind == ZonesEventData.Kind.ASSAULT
	var stealing: bool = is_place and show.event.kind == ZonesEventData.Kind.THIEVES
	# Sul Colosso no: è lui che si vede.
	var marching: bool = running and show.event.kind == ZonesEventData.Kind.COLOSSUS
	# Sul cimelio in bocca a uno di loro, una luce sottile.
	_pillar.scale.x = THIN if stealing else 1.0
	_pillar.scale.z = _pillar.scale.x
	_pillar_on = is_place and not (charging and running) and not (stealing and not running) and not marching
	_ring_on = charging or holding
	_trader_on = is_place and show.event.kind == ZonesEventData.Kind.TRADER
	_share = minf(show.left / show.total, 1.2) if running and show.event.kind == ZonesEventData.Kind.GUSHER else 1.0
	if not (is_place or holding) or show.spot() == _at:
		return
	_at = show.spot()
	_pillar.position = TerrainData.ground(terrain, _at, HEIGHT * 0.5 - 0.1)
	for light: MeshInstance3D in [_pillar, _ring]:
		(light.material_override as ShaderMaterial).set_shader_parameter(&"tint", show.event.color)
	if _ring_on:
		_ring.mesh = _wall(_at, config.plain_radius if charging else config.assault_leave)
	_trader.position = TerrainData.ground(terrain, _at, 0.0)
	_shadow.position = TerrainData.ground(terrain, _at, 0.05)
	_shadow.basis = TerrainData.lean(terrain, _at) if terrain != null else Basis.IDENTITY


## Da collegare al segnale staged_changed delle carte (CardScene): lì le luci non si vedono.
func on_staged_changed(active: bool) -> void:
	for light: MeshInstance3D in [_pillar, _ring]:
		light.layers = 0 if active else 1


func _process(delta: float) -> void:
	_clock += delta * _sim_speed
	_pillar_strength = move_toward(_pillar_strength, 1.0 if _pillar_on else 0.0, delta / GROW_SECONDS)
	_ring_strength = move_toward(_ring_strength, RING_STRENGTH if _ring_on else 0.0, delta / GROW_SECONDS)
	_light(_pillar, _pillar_strength)
	_light(_ring, _ring_strength)
	# Il filone si abbassa mentre si svuota: resta appoggiato a terra.
	_pillar.scale.y = lerpf(0.12, 1.0, _share)
	if _at != Vector2.INF:
		_pillar.position = TerrainData.ground(terrain, _at, HEIGHT * 0.5 * _pillar.scale.y - 0.1)
	_trader.visible = _trader_on
	_shadow.visible = _trader_on
	if _trader_on:
		var view: Basis = CameraConfig.sprite_basis(_tilt, _turn)
		var tall: float = 1.0 + TRADER_BREATH * sin(_clock * 2.2)
		_trader.basis = view.scaled_local(Vector3(1.0, tall, 1.0))
		_trader.position = TerrainData.ground(terrain, _at, 0.0) + view.y * TRADER_SIZE * 0.5 * tall
	_moon_share = move_toward(_moon_share, 1.0 if _moon else 0.0, delta / MOON_SECONDS)
	_veil.visible = _moon_share > 0.0
	_veil.color = Color.WHITE.lerp(MOON_TINT, _moon_share)


func _light(light: MeshInstance3D, strength: float) -> void:
	light.visible = strength > 0.0
	var paint: ShaderMaterial = light.material_override
	paint.set_shader_parameter(&"clock", _clock)
	paint.set_shader_parameter(&"strength", strength)


# Una striscia in piedi lungo il cerchio, appoggiata al terreno.
func _wall(center: Vector2, radius: float) -> ArrayMesh:
	var spots: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	for n: int in RING_STEPS + 1:
		var spot: Vector2 = center + Vector2.from_angle(TAU * n / RING_STEPS) * radius
		for up: float in [0.0, 1.0]:
			spots.append(TerrainData.ground(terrain, spot, RING_HEIGHT * up - 0.1))
			uvs.append(Vector2(float(n) * 0.25, 1.0 - up))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	return mesh
