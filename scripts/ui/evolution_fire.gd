class_name EvolutionFire
extends EvolutionShell
## Il fuoco (furetto): il mostro brucia dai piedi in su, resta una figura di cenere con le vene di brace,
## che si sfalda; il corpo nuovo ne esce in fiamme, e le fiamme si raccolgono in ciò che ha in più.

const FLAME: Shader = preload("res://shaders/evolve_flame.gdshader")
const MOTE: Shader = preload("res://shaders/evolve_mote.gdshader")
const SPARKS: int = 70
const FLAKES: int = 150
## I due fogli di fiamme stanno appena dietro e appena davanti ai corpi (unità).
const BEHIND: float = -0.06
const AHEAD: float = 0.08
## Il foglio, in grandezze del mostro nuovo.
const SHEET: Vector2 = Vector2(1.7, 1.9)

var _back: ShaderMaterial
var _front: ShaderMaterial
var _sparks: ShaderMaterial
var _flakes: ShaderMaterial
var _clock: float = 0.0
var _light: float = 0.0
var _beat: float = 0.0
var _beats_done: int = 0
var _burst: float = -1.0


func build() -> void:
	_back = _flames(BEHIND, 0.0)
	_front = _flames(AHEAD, 3.7)
	var ramp: PackedColorArray = cast.shell.ramp
	_sparks = _motes(SPARKS, 0.022, ramp[3], ramp[1], false)
	_flakes = _motes(FLAKES, 0.05, ramp[2], cast.shell.husk_dark, true)


func step(phase: EvolutionTiming.Phase, at: float, share: float, delta: float) -> void:
	_clock += delta
	_beat = maxf(_beat - delta * 3.2, 0.0)
	var strengths: Vector4 = cast.shell.light_strengths
	var back: float = 0.0
	var front: float = 0.0
	var sparks: float = 0.0
	match phase:
		EvolutionTiming.Phase.DESCEND:
			back = 0.16 * smoothstep(0.55, 1.0, share)
			front = 0.12 * smoothstep(0.55, 1.0, share)
			_light = strengths.x * 0.4 * smoothstep(0.55, 1.0, share)
		EvolutionTiming.Phase.SHUT:
			old_skin.set_shader_parameter(&"burn", clampf(share * 1.12, 0.001, 1.0))
			old_skin.set_shader_parameter(&"veins", share)
			# Salgono con la riga che brucia, poi calano quando ha finito.
			var dies: float = smoothstep(0.72, 1.0, share)
			back = lerpf(eased(0.16, 0.66, minf(share * 1.5, 1.0)), 0.1, dies)
			front = lerpf(eased(0.12, 0.34, minf(share * 1.4, 1.0)), 0.0, dies)
			sparks = 1.0 - 0.6 * dies
			_light = lerpf(eased(strengths.x * 0.4, strengths.x, minf(share * 2.0, 1.0)), strengths.y, dies)
		EvolutionTiming.Phase.HUSH:
			while _beats_done < cast.timing.beats.size() and at >= cast.timing.beats[_beats_done]:
				_beats_done += 1
				_beat = 1.0
			old_skin.set_shader_parameter(&"burn", 1.0)
			old_skin.set_shader_parameter(&"veins", lerpf(1.0, 0.28, smoothstep(0.0, 0.5, share)) + _beat * 1.3)
			back = lerpf(0.1, 0.0, minf(share * 3.0, 1.0)) + _beat * 0.12
			sparks = 0.12 + _beat * 0.4
			_light = strengths.y + _beat * strengths.x * 0.6
		EvolutionTiming.Phase.BREAK:
			_burst = at
			old_skin.set_shader_parameter(&"veins", 1.6)
			old_skin.set_shader_parameter(&"crumble", clampf(share * 1.5, 0.001, 1.0))
			new_skin.set_shader_parameter(&"heat", 1.0)
			back = eased(0.2, 0.92, minf(share * 2.2, 1.0))
			front = 0.24 * sin(PI * share)
			sparks = 1.0
			_light = eased(strengths.y, strengths.z, minf(share * 2.5, 1.0))
		EvolutionTiming.Phase.SHOWN:
			_burst = cast.timing.breaks + at
			# Il fuoco lascia il corpo e si raccoglie nei suoi punti.
			var gathers: float = smoothstep(0.05, 0.8, share)
			new_skin.set_shader_parameter(&"heat", maxf(1.0 - gathers, 0.0))
			new_skin.set_shader_parameter(&"mark_glow", smoothstep(0.4, 0.8, share))
			back = lerpf(0.92, 0.0, smoothstep(0.0, 0.62, share))
			sparks = lerpf(1.0, 0.3, share)
			_light = lerpf(strengths.z, strengths.w, gathers)
		EvolutionTiming.Phase.NAMED:
			_burst = cast.timing.breaks + cast.timing.shown + at
			new_skin.set_shader_parameter(&"heat", 0.0)
			new_skin.set_shader_parameter(&"mark_glow", 1.0 - smoothstep(0.2, 1.0, share))
			sparks = lerpf(0.3, 0.0, share)
			_light = lerpf(strengths.w, 0.0, share)
	_back.set_shader_parameter(&"power", back)
	_front.set_shader_parameter(&"power", front)
	_sparks.set_shader_parameter(&"amount", sparks)
	_flakes.set_shader_parameter(&"burst", maxf(_burst, 0.0))
	for material: ShaderMaterial in [_back, _front, _sparks, _flakes, old_skin, new_skin] as Array[ShaderMaterial]:
		material.set_shader_parameter(&"clock", _clock)


func light() -> float:
	# Trema come una fiamma.
	return _light * (0.88 + 0.12 * sin(_clock * 23.0) * sin(_clock * 13.7))


func finish() -> void:
	visible = false
	_light = 0.0
	new_skin.set_shader_parameter(&"heat", 0.0)
	new_skin.set_shader_parameter(&"mark_glow", 0.0)


func _flames(ahead: float, seed_number: float) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = FLAME
	material.set_shader_parameter(&"ramp", cast.shell.ramp)
	material.set_shader_parameter(&"seed", seed_number)
	material.set_shader_parameter(&"dense", 1.0 if ahead < 0.0 else 0.42)
	# Larghe quanto il mostro: di più in basso, dove brucia.
	material.set_shader_parameter(&"wide", 0.62)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(cast.new_size.x, maxf(cast.new_size.y, cast.new_size.x * 0.75)) * SHEET
	quad.center_offset = Vector3(0.0, quad.size.y * 0.5 - 0.04, 0.0)
	_add(quad, material).position.z = ahead
	return material


# Un mucchio di cose che volano; flakes = scaglie, che nascono sul corpo di prima.
func _motes(count: int, size: float, hot: Color, cool: Color, flakes: bool) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = MOTE
	material.set_shader_parameter(&"hot", hot)
	material.set_shader_parameter(&"cool", cool)
	material.set_shader_parameter(&"burst", 0.0 if flakes else -1.0)
	material.set_shader_parameter(&"rise", cast.new_size.y * 1.9)
	material.set_shader_parameter(&"push", cast.new_size.x * 0.75)
	material.set_shader_parameter(&"fall", cast.new_size.y * 1.6)
	var shape: ArrayMesh = _chip(size * cast.new_side)
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = shape
	many.instance_count = count
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 11 if flakes else 5
	for k: int in count:
		var at: Vector3
		if flakes:
			var point: Vector3 = cast.old_rig.points[dice.randi() % cast.old_rig.points.size()]
			at = Vector3((point.x / cast.old_rig.picture_size - 0.5) * cast.old_side * (-1.0 if cast.looks_right else 1.0), (1.0 - point.y / cast.old_rig.picture_size) * cast.old_side * 0.8, AHEAD)
		else:
			at = Vector3(dice.randf_range(-0.55, 0.55) * cast.new_size.x, dice.randf_range(0.0, 0.3) * cast.new_size.y, AHEAD * (1.0 if k % 2 == 0 else -1.0))
		many.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * dice.randf_range(0.5, 1.3)), at))
		many.set_instance_custom_data(k, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.multimesh = many
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.extra_cull_margin = 6.0
	add_child(view)
	return material


# Una scaglia: un rombo un po' storto.
func _chip(size: float) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0.0, 1.0, 0.0) * size, Vector3(0.62, 0.1, 0.0) * size, Vector3(0.05, -0.8, 0.0) * size, Vector3(-0.55, -0.1, 0.0) * size])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _add(mesh: Mesh, material: ShaderMaterial) -> MeshInstance3D:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	return view
