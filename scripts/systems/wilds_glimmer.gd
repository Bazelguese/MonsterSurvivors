class_name WildsGlimmer
extends Node3D
## Le luci della notte nel Bosco vecchio (scelte da Davide il 2026-12-28, "Sì direi B"): lucciole e raggi di luna.
## Sono sempre le stesse poche strisce, che lo shader ripete attorno al domatore: quante e quanto grandi in
## data/config/wilds.tres, i colori e la forza nelle ore (WildsHourData). Solo da vedere.

const SPARK: Shader = preload("res://shaders/wilds_spark.gdshader")
const BEAM: Shader = preload("res://shaders/wilds_beam.gdshader")
const TALLEST: float = 60.0

@export var config: WildsConfig
@export var terrain: TerrainData

var _spark: ShaderMaterial = ShaderMaterial.new()
var _beam: ShaderMaterial = ShaderMaterial.new()
var _clock: float = 0.0
var _sim_speed: float = 1.0
var _tilt: float = 45.0
var _turn: float = 0.0


func _ready() -> void:
	_spark.shader = SPARK
	_beam.shader = BEAM
	for material: ShaderMaterial in materials():
		WildsLand.teach(material, config, terrain)
	_spark.set_shader_parameter(&"tile", config.spark_tile)
	_spark.set_shader_parameter(&"size", config.spark_size)
	_spark.set_shader_parameter(&"heights", config.spark_heights)
	_beam.set_shader_parameter(&"tile", config.beam_tile)
	_beam.set_shader_parameter(&"size", config.beam_long)
	_beam.set_shader_parameter(&"widths", config.beam_widths)
	_scatter(config.spark_count, config.spark_tile, _spark)
	_scatter(config.beam_count, config.beam_tile, _beam)


## Quelli a cui dire anche terra malata e temporale.
func materials() -> Array[ShaderMaterial]:
	return [_spark, _beam]


func on_tamer_position_changed(at: Vector3) -> void:
	position = at
	for material: ShaderMaterial in materials():
		material.set_shader_parameter(&"walker", Vector2(at.x, at.z))


func on_tilt_changed(tilt_degrees: float) -> void:
	_tilt = tilt_degrees
	_tell_view()


func on_turn_changed(turn_degrees: float) -> void:
	_turn = turn_degrees
	_tell_view()


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


## Da ZonesWood: la luce di adesso.
func light(look: WildsHourData) -> void:
	for material: ShaderMaterial in materials():
		material.set_shader_parameter(&"dream", look.dream)
	_spark.set_shader_parameter(&"tone", look.spark_tone)
	_beam.set_shader_parameter(&"tone", look.beam_tone)
	visible = look.dream > 0.0


func _process(delta: float) -> void:
	_clock += delta * _sim_speed
	for material: ShaderMaterial in materials():
		material.set_shader_parameter(&"clock", _clock)


func _tell_view() -> void:
	var view: Basis = CameraConfig.sprite_basis(_tilt, _turn)
	_spark.set_shader_parameter(&"cam_right", view.x)
	_spark.set_shader_parameter(&"cam_up", view.y)


func _scatter(count: int, tile: float, material: ShaderMaterial) -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 41
	var card: QuadMesh = QuadMesh.new()
	card.size = Vector2.ONE
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = card
	many.instance_count = count
	for k: int in count:
		many.set_instance_transform(k, Transform3D.IDENTITY)
		many.set_instance_custom_data(k, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.multimesh = many
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.custom_aabb = AABB(Vector3(-tile * 0.6, -TALLEST, -tile * 0.6), Vector3(tile * 1.2, TALLEST * 2.0, tile * 1.2))
	add_child(view)
