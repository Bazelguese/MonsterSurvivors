class_name HabitatPlace
extends Node3D
## Un habitat costruito dai suoi dati (HabitatData): il modello coi suoi colori, le luci, i chiarori, la polvere che
## sale, l'acqua. Lo accende e lo spegne HabitatStage, uno per volta. Tempo reale.

const PAINT: Shader = preload("res://shaders/habitat.gdshader")
const WATER: Shader = preload("res://shaders/habitat_water.gdshader")
const FALL: Shader = preload("res://shaders/hub_fall.gdshader")
const SOFT: Shader = preload("res://shaders/hub_soft.gdshader")
## Questi gruppi hanno la tinta piana, senza macchie; questi si muovono col vento.
const SMOOTH: Array[String] = ["crystal", "glow", "straw", "leaf", "petal", "cap", "sprout", "shell", "cloth"]
const SMOOTH_SPECKLE: float = 0.12
const SWAY: float = 0.05
const WATER_WIDE: float = 60.0
## La cascata, due salti: quota da e a, mezza larghezza sopra e sotto, quanto è avanti sopra e sotto.
const FALLS: Array[PackedFloat32Array] = [[9.4, 3.3, 1.25, 1.4, -1.9, -1.3], [3.45, -0.1, 1.5, 1.9, -0.9, 0.35]]
const FALL_CUTS: Vector2i = Vector2i(10, 7)
const FALL_SHINE: float = 0.55
## I puntini spariscono più vicini di così.
const MOTE_NEAR: Vector2 = Vector2(1.8, 2.8)

var data: HabitatData
var _paints: Array[ShaderMaterial] = []
var _water: ShaderMaterial
var _motes: Array[MultiMesh] = []
var _clock: float = 0.0


func build(from: HabitatData, model: Node, mirror: Texture2D) -> void:
	data = from
	add_child(model)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		_paint(node as MeshInstance3D)
	for light: HabitatLight in data.lights:
		_add_light(light)
	for glow: HabitatGlow in data.glows:
		_add_glow(glow)
	for motes: HabitatMotes in data.motes:
		_add_motes(motes)
	if data.moon_size > 0.0:
		_add_moon()
	if data.has_water:
		_add_water(mirror)
	if data.has_fall:
		_add_fall()


## Un istante in più. swimmer: chi è nell'acqua (x, z) e quanto.
func live(delta: float, swimmer: Vector3) -> void:
	_clock += delta
	for paint: ShaderMaterial in _paints:
		paint.set_shader_parameter(&"clock", _clock)
	if _water != null:
		_water.set_shader_parameter(&"clock", _clock)
		_water.set_shader_parameter(&"swimmer", swimmer)
	for k: int in _motes.size():
		_float_motes(_motes[k], data.motes[k])


func _paint(node: MeshInstance3D) -> void:
	for k: int in node.mesh.get_surface_count():
		var group: String = node.mesh.surface_get_material(k).resource_name
		var paint: ShaderMaterial = ShaderMaterial.new()
		paint.shader = PAINT
		if SMOOTH.has(group):
			paint.set_shader_parameter(&"speckle", SMOOTH_SPECKLE)
		if group == "leaf":
			paint.set_shader_parameter(&"sway", SWAY)
		node.set_surface_override_material(k, paint)
		_paints.append(paint)


func _add_light(from: HabitatLight) -> void:
	var light: Light3D
	if from.is_beam:
		var beam: SpotLight3D = SpotLight3D.new()
		beam.spot_range = from.reach
		beam.spot_angle = from.angle
		light = beam
	else:
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.omni_range = from.reach
		light = lamp
	light.light_color = from.color
	light.light_energy = from.energy
	light.shadow_enabled = from.has_shadow
	light.shadow_blur = 0.6
	# Meno di così le facce piatte si rigano d'ombra.
	light.shadow_bias = 0.12
	light.shadow_normal_bias = 3.0
	add_child(light)
	light.position = from.at
	if from.is_beam:
		light.basis = Basis.looking_at(from.aim - from.at, Vector3.BACK)


func _add_glow(from: HabitatGlow) -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = from.size
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SOFT
	paint.set_shader_parameter(&"tone", from.color)
	paint.set_shader_parameter(&"shape", 1 if from.is_shaft else 0)
	var node: MeshInstance3D = _add_mesh(quad, paint)
	node.position = from.at
	node.rotation_degrees.z = from.tilt_degrees


func _add_motes(from: HabitatMotes) -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * from.size
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = quad
	many.instance_count = from.count
	many.custom_aabb = AABB(from.at - from.area, from.area * 2.0)
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = many
	var paint: StandardMaterial3D = _flat(from.color)
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	# Uno troppo vicino alla telecamera sarebbe un quadratone.
	paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	paint.distance_fade_min_distance = MOTE_NEAR.x
	paint.distance_fade_max_distance = MOTE_NEAR.y
	node.material_override = paint
	add_child(node)
	_motes.append(many)


func _float_motes(many: MultiMesh, from: HabitatMotes) -> void:
	for k: int in from.count:
		var up: float = fposmod(_luck(k, 2) + _clock * 0.02 * (1.0 + _luck(k, 4)), 1.0) - 0.5
		var off: Vector3 = Vector3(_luck(k, 1) - 0.5, up, _luck(k, 3) - 0.5) * from.area
		off += Vector3(0.25 * sin(_clock * 0.5 + k), 0.0, 0.2 * cos(_clock * 0.4 + k))
		many.set_instance_transform(k, Transform3D(Basis.IDENTITY, from.at + off))


static func _luck(k: int, what: int) -> float:
	return fposmod(sin(k * 12.9898 + what * 78.2) * 43758.5, 1.0)


func _add_moon() -> void:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = data.moon_size
	ball.height = data.moon_size * 2.0
	ball.radial_segments = 24
	ball.rings = 12
	var paint: StandardMaterial3D = _flat(data.moon_color)
	paint.disable_fog = true
	_add_mesh(ball, paint).position = data.moon


func _add_water(mirror: Texture2D) -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * WATER_WIDE
	_water = ShaderMaterial.new()
	_water.shader = WATER
	_water.set_shader_parameter(&"mirror", mirror)
	_add_mesh(plane, _water).layers = HubMirror.NOT_MIRRORED


func _add_fall() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for jump: PackedFloat32Array in FALLS:
		for i: int in FALL_CUTS.x:
			for j: int in FALL_CUTS.y:
				for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var at: Vector2 = Vector2(i + corner.x, j + corner.y) / Vector2(FALL_CUTS)
					var across: float = at.x * 2.0 - 1.0
					tool.set_uv(at)
					tool.add_vertex(Vector3(data.fall.x + across * lerpf(jump[2], jump[3], at.y), lerpf(jump[0], jump[1], at.y),
							data.fall.y + lerpf(jump[4], jump[5], 1.0 - pow(1.0 - at.y, 2.5)) + (1.0 - across * across) * 0.4))
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = FALL
	paint.set_shader_parameter(&"shine", FALL_SHINE)
	_add_mesh(tool.commit(), paint)


func _add_mesh(mesh: Mesh, paint: Material) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


static func _flat(color: Color) -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	return paint
