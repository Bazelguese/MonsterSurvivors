class_name BardSparks
extends MultiMeshInstance3D
## La luce della Bardatura che si muove da sola (passo BD4): run la fa correre da un punto a un altro (il mostro che si
## scioglie ed entra, o esce), burst la fa salire dal terreno. Quadretti in un gruppo solo, creati all'avvio e riusati.

const MOST: int = 240
const SHADER: Shader = preload("res://shaders/bard_mote.gdshader")
const SIZE: Vector2 = Vector2(0.05, 0.12)

# Per ogni scintilla: da dove parte, dove va, di quanto si allarga in mezzo, quando parte e quanto dura.
var _from: PackedVector3Array = PackedVector3Array()
var _to: PackedVector3Array = PackedVector3Array()
var _bend: PackedVector3Array = PackedVector3Array()
var _late: PackedFloat32Array = PackedFloat32Array()
var _life: PackedFloat32Array = PackedFloat32Array()
var _big: PackedFloat32Array = PackedFloat32Array()
var _next: int = 0


func _ready() -> void:
	var square: QuadMesh = QuadMesh.new()
	square.size = Vector2.ONE
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHADER
	square.material = paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = square
	multimesh.instance_count = MOST
	custom_aabb = AABB(Vector3(-1000.0, -50.0, -1000.0), Vector3(2000.0, 100.0, 2000.0))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# I punti sono quelli del mondo.
	top_level = true
	global_transform = Transform3D.IDENTITY
	_from.resize(MOST)
	_to.resize(MOST)
	_bend.resize(MOST)
	_late.resize(MOST)
	_life.resize(MOST)
	_big.resize(MOST)
	clear()


func clear() -> void:
	_life.fill(0.0)
	for k: int in MOST:
		multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


## La luce corre da from a to in tanti secondi.
func run(from: Vector3, to: Vector3, count: int, light: PackedColorArray, seconds: float) -> void:
	for n: int in count:
		var side: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(0.0, 1.0), randf_range(-1.0, 1.0))
		_add(from + side * 0.35, to + side * 0.22, side * 0.5, randf() * seconds * 0.45, seconds * randf_range(0.5, 0.6), light)


## La luce sale dal terreno attorno a at.
func burst(at: Vector3, count: int, light: PackedColorArray) -> void:
	for n: int in count:
		var way: float = randf() * TAU
		var out: Vector3 = Vector3(sin(way), 0.0, cos(way))
		var from: Vector3 = at + out * randf_range(0.2, 0.75)
		_add(from, from + out * randf_range(0.1, 0.8) + Vector3.UP * randf_range(0.7, 2.3), Vector3.ZERO, randf() * 0.12, randf_range(0.3, 0.65), light)


## Un pezzo di ferro che scatta: due faville piccole.
func snap(at: Vector3, light: PackedColorArray) -> void:
	for n: int in 2:
		var out: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(0.1, 1.0), randf_range(-1.0, 1.0)) * 0.45
		_add(at, at + out, Vector3.ZERO, 0.0, randf_range(0.12, 0.24), light, 0.55)


func advance(step: float) -> void:
	for k: int in MOST:
		if _life[k] <= 0.0:
			continue
		if _late[k] > 0.0:
			_late[k] -= step
			continue
		_late[k] -= step
		var done: float = -_late[k] / _life[k]
		if done >= 1.0:
			_life[k] = 0.0
			multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		var at: Vector3 = _from[k].lerp(_to[k], done * done * (3.0 - 2.0 * done)) + _bend[k] * sin(PI * done)
		multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * lerpf(SIZE.x, SIZE.y, fposmod(k * 0.618, 1.0)) * _big[k] * (1.0 - done * done)), at))


func alive() -> int:
	return Array(_life).filter(func(left: float) -> bool: return left > 0.0).size()


func _add(from: Vector3, to: Vector3, bend: Vector3, late: float, life: float, light: PackedColorArray, size: float = 1.0) -> void:
	_from[_next] = from
	_big[_next] = size
	_to[_next] = to
	_bend[_next] = bend
	_late[_next] = late
	_life[_next] = life
	multimesh.set_instance_color(_next, light[mini(2 + randi() % 3, light.size() - 1)].srgb_to_linear())
	_next = (_next + 1) % MOST
