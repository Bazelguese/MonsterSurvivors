class_name BossDust
extends MultiMeshInstance3D
## La polvere in cui si disfa la massa dentro al boss in 3D quando è vinto. I granelli li muove lo
## shader boss_dust: qui si dice solo dove e da quanti secondi. Numeri: data/config/boss_model.tres.

const SHADER: Shader = preload("res://shaders/boss_dust.gdshader")

var _paint: ShaderMaterial


func setup(config: BossModelConfig) -> void:
	name = "Dust"
	top_level = true
	visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var grain: QuadMesh = QuadMesh.new()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = grain
	multimesh.instance_count = config.dust_count
	for k: int in config.dust_count:
		multimesh.set_instance_transform(k, Transform3D.IDENTITY)
	_paint = ShaderMaterial.new()
	_paint.shader = SHADER
	_paint.set_shader_parameter(&"pours", config.melt_at.y - config.melt_at.x)
	_paint.set_shader_parameter(&"seconds", config.dust_seconds)
	_paint.set_shader_parameter(&"reach", config.dust_reach * config.size)
	_paint.set_shader_parameter(&"size", config.dust_size * config.size)
	_paint.set_shader_parameter(&"color", config.dust_color)
	material_override = _paint
	# Salgono ben oltre il punto da cui nascono.
	extra_cull_margin = config.dust_reach * config.size * 2.0


## age = da quanti secondi si disfa (meno di zero = niente), at = dove, nel mondo.
func show_at(age: float, at: Vector3) -> void:
	visible = age >= 0.0
	if visible:
		global_position = at
		_paint.set_shader_parameter(&"age", age)
