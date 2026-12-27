class_name CampFire
extends Node3D
## Il falò del bivacco (pagina Squadra): tronchi incrociati, lingue di fuoco in pixel art del forno
## degli effetti, faville che salgono, e la luce che trema. Misure in data/config/camp.tres.

const RAMPS: VfxRamps = preload("res://data/config/vfx_ramps.tres")
const FLAME: VfxSheet = preload("res://data/vfx/flame3d_tongue.tres")
const SHADER: Shader = preload("res://shaders/camp_fire.gdshader")
const LOG_COLORS: Array[Color] = [Color(0.30, 0.13, 0.07), Color(0.16, 0.08, 0.07)]
const EMBER_SIZE: float = 0.05

var _config: CampConfig
var _flames: Array[ShaderMaterial] = []
var _tongues: Array[MeshInstance3D] = []
var _embers: MultiMesh
var _clock: float = 0.0


func build(config: CampConfig) -> void:
	_config = config
	position = config.fire_at
	_build_logs()
	_build_flames()
	_build_embers()
	advance(0.0)


## Si gira verso la camera.
func face(turn: float) -> void:
	for tongue: MeshInstance3D in _tongues:
		tongue.basis = CameraConfig.sprite_basis(0.0, turn)


func advance(delta: float) -> void:
	_clock += delta
	for flame: ShaderMaterial in _flames:
		flame.set_shader_parameter(&"clock", _clock * _config.flame_fps)
	for k: int in _embers.instance_count:
		var share: float = fposmod(_clock / _config.ember_seconds + _noise(k), 1.0)
		var turn: int = floori(_clock / _config.ember_seconds + _noise(k))
		var from: float = _noise(k * 7 + turn * 3) * TAU
		var away: float = 0.15 + 0.5 * share * _noise(k * 5 + turn)
		var at: Vector3 = Vector3(cos(from) * away + 0.12 * sin(share * 9.0 + k), 0.5 + share * _config.ember_height, sin(from) * away)
		var size: float = EMBER_SIZE * (1.0 if share < 0.55 else 0.6) * float(share < 0.6 + 0.4 * _noise(k + turn))
		_embers.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * size), at))


## Quanto è forte la luce adesso (attorno a 1): non sta mai ferma, ma non lampeggia.
func glow() -> float:
	return 1.0 + _config.flicker * (0.6 * sin(_clock * 5.3) + 0.4 * sin(_clock * 11.7 + 1.3))


func _build_logs() -> void:
	for k: int in _config.logs:
		var trunk: CylinderMesh = CylinderMesh.new()
		trunk.top_radius = 0.07
		trunk.bottom_radius = 0.09
		trunk.height = 1.25
		trunk.radial_segments = 6
		var bark: StandardMaterial3D = StandardMaterial3D.new()
		bark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bark.albedo_color = LOG_COLORS[k % LOG_COLORS.size()]
		trunk.material = bark
		var angle: float = k * TAU / _config.logs
		_add(trunk, Transform3D(Basis.from_euler(Vector3(deg_to_rad(76.0), PI * 0.5 - angle, 0.0)), Vector3(cos(angle) * 0.4, 0.13, sin(angle) * 0.4)))


func _build_flames() -> void:
	for k: int in _config.tongues.size():
		# x e z: dove, y: quanto è alta.
		var tongue: Vector3 = _config.tongues[k]
		var flame: ShaderMaterial = ShaderMaterial.new()
		flame.shader = SHADER
		flame.set_shader_parameter(&"sheet", FLAME.texture)
		flame.set_shader_parameter(&"columns", float(FLAME.columns))
		flame.set_shader_parameter(&"loop", Vector2(FLAME.intro_frames, FLAME.loop_frames))
		flame.set_shader_parameter(&"warm", RAMPS.shader_warm())
		flame.set_shader_parameter(&"start", _noise(k))
		flame.set_shader_parameter(&"flip", k % 2 == 1)
		_flames.append(flame)
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2(float(FLAME.frame_size.x) / FLAME.frame_size.y, 1.0) * tongue.y
		quad.center_offset = Vector3(0.0, tongue.y * 0.42 + 0.12, 0.0)
		quad.material = flame
		_tongues.append(_add(quad, Transform3D(Basis.IDENTITY, Vector3(tongue.x, 0.0, tongue.z))))


func _build_embers() -> void:
	var spark: QuadMesh = QuadMesh.new()
	var hot: StandardMaterial3D = StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = Color(1.0, 0.62, 0.2)
	hot.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hot.billboard_keep_scale = true
	spark.material = hot
	_embers = MultiMesh.new()
	_embers.transform_format = MultiMesh.TRANSFORM_3D
	_embers.mesh = spark
	_embers.instance_count = _config.embers
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = _embers
	node.extra_cull_margin = 6.0
	add_child(node)


func _add(mesh: Mesh, at: Transform3D) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.transform = at
	add_child(node)
	return node


# Un numero da 0 a 1, sempre lo stesso per lo stesso k.
static func _noise(k: int) -> float:
	return fposmod(sin(k * 12.9898 + 4.1) * 43758.5453, 1.0)
