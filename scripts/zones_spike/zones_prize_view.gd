class_name ZonesPrizeView
extends Node3D
## I premi accesi nelle roccaforti libere (prova sulla brughiera): una colonna di luce
## del colore del premio, che cresce quando si accende e si spegne quando è preso.
## Solo disegno; il simbolo lo mette la schermata (ZonesHud).

@export var config: ZonesConfig
@export var terrain: TerrainData
@export var material: ShaderMaterial

const RADIUS: float = 0.95
const HEIGHT: float = 9.0
const GROW_SECONDS: float = 0.6

var _pillars: Array[MeshInstance3D] = []
var _strength: PackedFloat32Array = PackedFloat32Array()
var _states: PackedByteArray = PackedByteArray()
var _clock: float = 0.0
var _sim_speed: float = 1.0


func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	for pillar: MeshInstance3D in _pillars:
		pillar.queue_free()
	_pillars.clear()
	_strength.resize(config.strongholds.size())
	_states.resize(config.strongholds.size())
	for place: StrongholdData in config.strongholds:
		var shape: CylinderMesh = CylinderMesh.new()
		shape.top_radius = RADIUS
		shape.bottom_radius = RADIUS
		shape.height = HEIGHT
		shape.cap_top = false
		shape.cap_bottom = false
		var pillar: MeshInstance3D = MeshInstance3D.new()
		pillar.mesh = shape
		pillar.material_override = material.duplicate()
		(pillar.material_override as ShaderMaterial).set_shader_parameter(&"tint", place.prize.color)
		pillar.position = TerrainData.ground(terrain, place.center + place.prize_spot, HEIGHT * 0.5 - 0.1)
		pillar.visible = false
		add_child(pillar)
		_pillars.append(pillar)


func on_states_changed(states: PackedByteArray) -> void:
	_states = states


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da collegare al segnale staged_changed delle carte (CardScene): lì le luci non si vedono.
func on_staged_changed(active: bool) -> void:
	visible = not active


func _process(delta: float) -> void:
	_clock += delta * _sim_speed
	for k: int in _pillars.size():
		_strength[k] = move_toward(_strength[k], 1.0 if _states[k] == ZonesPrizes.State.LIT else 0.0, delta / GROW_SECONDS)
		_pillars[k].visible = _strength[k] > 0.0
		if _pillars[k].visible:
			_pillars[k].scale = Vector3(1.0, maxf(_strength[k], 0.05), 1.0)
			_pillars[k].position.y = TerrainData.ground(terrain, Vector2(_pillars[k].position.x, _pillars[k].position.z)).y + HEIGHT * 0.5 * _pillars[k].scale.y - 0.1
			var paint: ShaderMaterial = _pillars[k].material_override
			paint.set_shader_parameter(&"clock", _clock)
			paint.set_shader_parameter(&"strength", _strength[k])
