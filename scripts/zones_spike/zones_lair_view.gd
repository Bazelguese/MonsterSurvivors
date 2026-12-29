class_name ZonesLairView
extends Node3D
## La tana del boss (prova sulla brughiera): una conca con un varco solo
## (le rocce attorno sono di ZonesLandmarks). Finché è chiusa tre massi lo tappano; quando si apre sprofondano e dentro si
## accende una colonna di luce; quando il gigante si sveglia i massi risalgono. Solo disegno.

@export var config: ZonesConfig
@export var terrain: TerrainData
@export var light_material: ShaderMaterial
@export var rock_material: ShaderMaterial
@export var plug_shapes: Array[Mesh] = []

const PLUG_SIZE: Vector3 = Vector3(3.6, 5.2, 3.0)
const PLUG_STEP: float = 4.6
const PLUG_DEPTH: float = 7.0
const SINK_SECONDS: float = 1.8
const CLOSE_SECONDS: float = 0.7
## Quanto restano sotto i massi quando il varco si richiude: bassi, per non coprire la lotta.
const SHUT_SHARE: float = 0.72
## L'anello dove sbuca il gigante: quanti massi, quanto ci mettono a uscire.
const RING_ROCKS: int = 34
const RING_SECONDS: float = 1.6
const RING_SIZE: Vector3 = Vector3(3.4, 2.3, 2.6)
const PILLAR_RADIUS: float = 2.4
const PILLAR_HEIGHT: float = 16.0

var _plugs: Array[MeshInstance3D] = []
var _pillar: MeshInstance3D
var _shut: bool = false
# Dove è sbucato il gigante: un anello di massi chiude la battaglia.
var _ring: Array[MeshInstance3D] = []
var _ring_center: Vector2 = Vector2.ZERO
var _ring_share: float = 0.0
# Chi arriva col buio: i massi compaiono tutti insieme, quando la luna è spenta da tanto.
var _ring_in: float = 0.0
var _is_dark: bool = false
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


## Da ZonesGiant: il varco si chiude alle spalle del domatore.
func on_arena_entered(_index: int) -> void:
	_shut = true


## Da ZonesGiant: sbuca qui. I massi salgono tutto attorno, bassi, e la tana si spegne.
func on_surfaced(center: Vector2) -> void:
	_ring_center = center
	_pillar.visible = false
	for n: int in RING_ROCKS:
		var rock: MeshInstance3D = MeshInstance3D.new()
		rock.mesh = plug_shapes[n % plug_shapes.size()]
		rock.material_override = rock_material
		rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rock)
		_ring.append(rock)
	var body: BossBodyData = config.boss.body if config.boss != null else null
	_is_dark = body != null and body.comes_in_dark()
	_ring_in = body.rise_blink.x if _is_dark else 0.0
	_raise_ring()


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func _process(delta: float) -> void:
	if _ring_in > 0.0:
		_ring_in -= delta * _sim_speed
	elif not _ring.is_empty() and _ring_share < 1.0:
		_ring_share = 1.0 if _is_dark else move_toward(_ring_share, 1.0, delta * _sim_speed / RING_SECONDS)
		_raise_ring()
	if not _is_open:
		return
	_clock += delta * _sim_speed
	var before: float = _share
	_share = move_toward(_share, SHUT_SHARE if _shut else 1.0, delta * _sim_speed / (CLOSE_SECONDS if _shut else SINK_SECONDS))
	if _share != before:
		_place()
	var paint: ShaderMaterial = _pillar.material_override
	paint.set_shader_parameter(&"clock", _clock)
	paint.set_shader_parameter(&"strength", _share)


func _raise_ring() -> void:
	for n: int in _ring.size():
		var angle: float = TAU * n / _ring.size()
		var at: Vector2 = _ring_center + Vector2.from_angle(angle) * (config.lair_radius + 0.6 + 0.9 * sin(n * 2.7))
		var up: float = clampf(_ring_share * 1.6 - 0.6 * absf(sin(n * 1.7)), 0.0, 1.0)
		_ring[n].basis = Basis(Vector3.UP, n * 1.9).scaled_local(RING_SIZE * (0.8 + 0.35 * absf(sin(n * 3.1))))
		_ring[n].position = TerrainData.ground(terrain, at, -RING_SIZE.y * 1.6 * (1.0 - ease(up, 0.4)))


# I massi stanno nel varco, dalla parte del centro della mappa.
func _place() -> void:
	var way: Vector2 = config.lair.direction_to(config.middle)
	for n: int in _plugs.size():
		var at: Vector2 = config.lair + way * (config.lair_radius + 1.0) - way.orthogonal() * (n - (_plugs.size() - 1) * 0.5) * PLUG_STEP
		_plugs[n].basis = Basis(Vector3.UP, n * 1.9).scaled_local(PLUG_SIZE)
		_plugs[n].position = TerrainData.ground(terrain, at, -PLUG_DEPTH * _share * _share)
		_plugs[n].visible = _share < 1.0
	_pillar.visible = _share > 0.0 and not _shut
