class_name HillsTerrain
extends Node3D
## PROVA delle colline (docs/PIANO_MAPPA3D.md, passo T3): il rilievo. Fa una
## volta sola la tabella delle quote e la usa per tutto: il disegno del terreno,
## la quota di chi cammina e le pareti che non si salgono.

const MARCH: float = 0.05  # passo con cui si esce da una parete
const MARCH_STEPS: int = 40
const SLOPE_REACH: float = 0.125
const FLAT_MARGIN: float = 40.0  # pianura attorno al campo, solo da vedere
const HEIGHT_CODE: String = "res://shaders/hills_height.gdshaderinc"

@export var config: HillsConfig

var _side: int = 0
var _heights: PackedFloat32Array = PackedFloat32Array()
var _wall: PackedByteArray = PackedByteArray()  # 1 se lì vicino c'è una parete
var _map: ImageTexture
var _limit: float = 0.0


func _ready() -> void:
	_limit = tan(deg_to_rad(config.max_slope))
	_build_table()
	_build_ground()


## La quota del terreno in un punto (x, z del mondo); fuori dal campo è piatto.
func height_at(p: Vector2) -> float:
	var x: float = (p.x / config.size + 0.5) * (_side - 1)
	var y: float = (p.y / config.size + 0.5) * (_side - 1)
	if x < 0.0 or y < 0.0 or x >= _side - 1 or y >= _side - 1:
		return 0.0
	var i: int = int(x)
	var j: int = int(y)
	var at: int = j * _side + i
	var u: float = x - i
	return lerpf(lerpf(_heights[at], _heights[at + 1], u), lerpf(_heights[at + _side], _heights[at + _side + 1], u), y - j)


## Verso dove sale il terreno, e di quanto per ogni unità.
func slope_at(p: Vector2) -> Vector2:
	return Vector2(height_at(p + Vector2(SLOPE_REACH, 0.0)) - height_at(p - Vector2(SLOPE_REACH, 0.0)),
			height_at(p + Vector2(0.0, SLOPE_REACH)) - height_at(p - Vector2(0.0, SLOPE_REACH))) / (2.0 * SLOPE_REACH)


func is_wall(p: Vector2) -> bool:
	return _near_wall(p) and slope_at(p).length_squared() > _limit * _limit


## Il punto libero più vicino: chi non sta su una parete resta dov'è, gli altri
## tornano in cima o in fondo, dalla parte più vicina. Spingendo contro una
## parete, quello che resta del passo è lo scivolare di lato.
func keep_out(p: Vector2) -> Vector2:
	if not is_wall(p):
		return p
	var up: Vector2 = slope_at(p).normalized()
	for n: int in range(1, MARCH_STEPS):
		var step: Vector2 = up * MARCH * n
		if not is_wall(p - step):
			return p - step
		if not is_wall(p + step):
			return p + step
	return p


## Dà il rilievo a un materiale il cui shader usa hills_height.gdshaderinc.
func teach(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"terrain_map", _map)
	material.set_shader_parameter(&"terrain_size", config.size)
	material.set_shader_parameter(&"terrain_cells", float(_side - 1))


## Se il terreno nasconde un punto alla camera.
func hides(from_eye: Vector3, point: Vector3) -> bool:
	for n: int in range(1, 24):
		# Fitto vicino al punto: è lì che una parete può coprire.
		var share: float = pow(n / 24.0, 2.0)
		var at: Vector3 = point.lerp(from_eye, share)
		if at.y < height_at(Vector2(at.x, at.z)):
			return true
	return false


func _near_wall(p: Vector2) -> bool:
	var i: int = int((p.x / config.size + 0.5) * (_side - 1))
	var j: int = int((p.y / config.size + 0.5) * (_side - 1))
	return i >= 0 and j >= 0 and i < _side and j < _side and _wall[j * _side + i] == 1


func _shape(p: Vector2) -> float:
	var high: float = 0.0
	for hill: Vector4 in config.hills:
		var far: float = p.distance_to(Vector2(hill.x, hill.y)) / hill.z
		if far < 1.0:
			high = maxf(high, hill.w * (0.5 + 0.5 * cos(PI * far)))
	for k: int in config.plateaus.size():
		var top: Vector4 = config.plateaus[k]
		var out: Vector2 = p - Vector2(top.x, top.y)
		high = maxf(high, top.w * (1.0 - clampf((out.length() - top.z) / config.wall_width, 0.0, 1.0)))
		for turn: float in [config.ramps[k].x, config.ramps[k].y]:
			var way: Vector2 = Vector2.from_angle(deg_to_rad(turn))
			var along: float = out.dot(way)
			if along <= 0.0:
				continue
			var ramp: float = top.w * (1.0 - clampf((along - top.z) / config.ramp_length, 0.0, 1.0))
			var aside: float = clampf((absf(out.cross(way)) - config.ramp_half_width) / config.wall_width, 0.0, 1.0)
			high = maxf(high, ramp * (1.0 - aside))
	return high


func _build_table() -> void:
	_side = roundi(config.size / config.cell) + 1
	_heights.resize(_side * _side)
	_wall.resize(_side * _side)
	for j: int in _side:
		for i: int in _side:
			_heights[j * _side + i] = _shape(Vector2(i, j) * config.cell - Vector2.ONE * config.size * 0.5)
	# Dove c'è una parete, con un quadretto di margine tutto attorno: chi è
	# lontano da ogni parete salta tutti gli altri conti.
	for j: int in range(1, _side - 2):
		for i: int in range(1, _side - 2):
			var at: int = j * _side + i
			var steep: Vector2 = Vector2(_heights[at + 1] - _heights[at], _heights[at + _side] - _heights[at]) / config.cell
			if steep.length() > _limit * 0.8:
				for dj: int in range(-1, 3):
					for di: int in range(-1, 3):
						_wall[clampi(j + dj, 0, _side - 1) * _side + clampi(i + di, 0, _side - 1)] = 1
	var image: Image = Image.create_from_data(_side, _side, false, Image.FORMAT_RF, _heights.to_byte_array())
	image.convert(Image.FORMAT_RH)  # questo formato si sfuma su ogni scheda video
	_map = ImageTexture.create_from_image(image)


func _build_ground() -> void:
	var highest: float = 0.0
	for h: float in _heights:
		highest = maxf(highest, h)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load("res://shaders/hills_ground.gdshader") as Shader
	material.set_shader_parameter(&"highest", highest)
	material.set_shader_parameter(&"wall_slope", _limit)
	teach(material)
	var fine: PlaneMesh = PlaneMesh.new()
	fine.size = Vector2.ONE * config.size
	fine.subdivide_width = _side - 2
	fine.subdivide_depth = _side - 2
	_add_plane(fine, material, Vector3.ZERO)
	# La pianura attorno: quattro lastre lisce.
	var long: float = config.size + FLAT_MARGIN * 2.0
	var off: float = (config.size + FLAT_MARGIN) * 0.5
	for side: float in [-1.0, 1.0]:
		var row: PlaneMesh = PlaneMesh.new()
		row.size = Vector2(long, FLAT_MARGIN)
		_add_plane(row, material, Vector3(0.0, 0.0, off * side))
		var column: PlaneMesh = PlaneMesh.new()
		column.size = Vector2(FLAT_MARGIN, config.size)
		_add_plane(column, material, Vector3(off * side, 0.0, 0.0))


func _add_plane(mesh: PlaneMesh, material: ShaderMaterial, at: Vector3) -> void:
	var view: MeshInstance3D = MeshInstance3D.new()
	view.mesh = mesh
	view.material_override = material
	view.position = at
	view.extra_cull_margin = 10.0
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
