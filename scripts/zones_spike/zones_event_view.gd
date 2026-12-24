class_name ZonesEventView
extends Node3D
## Nel mondo, gli eventi della brughiera (pezzo C6): una colonna di luce dove succede, e
## attorno al campo della grande carica un muro basso di luce che segue il terreno.

@export var config: ZonesConfig
@export var terrain: TerrainData
@export var material: ShaderMaterial

const RADIUS: float = 1.6
const HEIGHT: float = 16.0
const RING_STEPS: int = 160
const RING_HEIGHT: float = 3.2
const RING_STRENGTH: float = 0.55
const GROW_SECONDS: float = 0.5

var _pillar: MeshInstance3D
var _ring: MeshInstance3D
var _pillar_on: bool = false
var _ring_on: bool = false
var _pillar_strength: float = 0.0
var _ring_strength: float = 0.0
var _at: Vector2 = Vector2.INF
var _clock: float = 0.0
var _sim_speed: float = 1.0


func _ready() -> void:
	var shape: CylinderMesh = CylinderMesh.new()
	shape.top_radius = RADIUS
	shape.bottom_radius = RADIUS
	shape.height = HEIGHT
	shape.cap_top = false
	shape.cap_bottom = false
	_pillar = _new_light(shape)
	_ring = _new_light(null)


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


func on_event_shown(show: ZonesEvents.Show) -> void:
	var is_place: bool = show != null and show.event.kind != ZonesEventData.Kind.HUNT
	var charging: bool = is_place and show.event.kind == ZonesEventData.Kind.CHARGE
	_pillar_on = is_place and not (charging and show.phase == ZonesEvents.Phase.RUNNING)
	_ring_on = charging
	if not is_place or show.at == _at:
		return
	_at = show.at
	_pillar.position = TerrainData.ground(terrain, _at, HEIGHT * 0.5 - 0.1)
	for light: MeshInstance3D in [_pillar, _ring]:
		(light.material_override as ShaderMaterial).set_shader_parameter(&"tint", show.event.color)
	if charging:
		_ring.mesh = _wall(_at, config.plain_radius)


func _process(delta: float) -> void:
	_clock += delta * _sim_speed
	_pillar_strength = move_toward(_pillar_strength, 1.0 if _pillar_on else 0.0, delta / GROW_SECONDS)
	_ring_strength = move_toward(_ring_strength, RING_STRENGTH if _ring_on else 0.0, delta / GROW_SECONDS)
	_light(_pillar, _pillar_strength)
	_light(_ring, _ring_strength)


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
