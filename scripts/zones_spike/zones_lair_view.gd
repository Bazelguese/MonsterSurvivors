class_name ZonesLairView
extends Node3D
## La tana del boss (prova sulla brughiera): finché è chiusa tre massi tappano il varco;
## quando si apre sprofondano e dentro si accende una colonna di luce. Solo disegno.

@export var config: ZonesConfig
@export var terrain: TerrainData
@export var light_material: ShaderMaterial
@export var rock_material: ShaderMaterial
@export var plug_shapes: Array[Mesh] = []

const PLUG_SIZE: Vector3 = Vector3(3.6, 5.2, 3.0)
const PLUG_STEP: float = 4.6
const PLUG_DEPTH: float = 7.0
const SINK_SECONDS: float = 1.8
const PILLAR_RADIUS: float = 2.4
const PILLAR_HEIGHT: float = 16.0

var _plugs: Array[MeshInstance3D] = []
var _pillar: MeshInstance3D
var _is_open: bool = false
var _share: float = 0.0
var _clock: float = 0.0
var _sim_speed: float = 1.0


func _ready() -> void:
	for n: int in plug_shapes.size():
		var plug: MeshInstance3D = MeshInstance3D.new()
		plug.mesh = plug_shapes[n]
		plug.material_override = rock_material
		plug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(plug)
		_plugs.append(plug)
	var shape: CylinderMesh = CylinderMesh.new()
	shape.top_radius = PILLAR_RADIUS
	shape.bottom_radius = PILLAR_RADIUS
	shape.height = PILLAR_HEIGHT
	shape.cap_top = false
	shape.cap_bottom = false
	_pillar = MeshInstance3D.new()
	_pillar.mesh = shape
	_pillar.material_override = light_material.duplicate()
	(_pillar.material_override as ShaderMaterial).set_shader_parameter(&"tint", ZonesLair.COLOR)
	add_child(_pillar)
	_place()


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_pillar.position = TerrainData.ground(terrain, config.lair, PILLAR_HEIGHT * 0.5 - 0.1)
	_place()


func on_opened() -> void:
	_is_open = true


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func _process(delta: float) -> void:
	if not _is_open:
		return
	_clock += delta * _sim_speed
	if _share < 1.0:
		_share = minf(_share + delta * _sim_speed / SINK_SECONDS, 1.0)
		_place()
	var paint: ShaderMaterial = _pillar.material_override
	paint.set_shader_parameter(&"clock", _clock)
	paint.set_shader_parameter(&"strength", _share)


# I massi stanno nel varco, dalla parte del centro della mappa.
func _place() -> void:
	var way: Vector2 = config.lair.direction_to(Vector2.ZERO)
	for n: int in _plugs.size():
		var at: Vector2 = config.lair + way * (config.lair_radius + 1.0) - way.orthogonal() * (n - (_plugs.size() - 1) * 0.5) * PLUG_STEP
		_plugs[n].basis = Basis(Vector3.UP, n * 1.9).scaled_local(PLUG_SIZE)
		_plugs[n].position = TerrainData.ground(terrain, at, -PLUG_DEPTH * _share * _share)
		_plugs[n].visible = _share < 1.0
	_pillar.visible = _share > 0.0
