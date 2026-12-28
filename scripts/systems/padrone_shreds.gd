class_name PadroneShreds
extends MultiMeshInstance3D
## I brandelli del cappotto che volano quando il Padrone smette di fingere: pezzi di stoffa piatti che
## salgono, rallentano nell'aria e scendono girando. Li muove PadroneModel, col suo tempo.

const SHADER: Shader = preload("res://shaders/duel_rubble.gdshader")
const MOST: int = 64
const GRAVITY: float = 3.4
## Quanto l'aria li frena: sono stoffa, non sassi.
const DRAG: float = 2.6

class Shred:
	var left: float = 0.0
	var life: float = 1.0
	var at: Vector3
	var way: Vector3
	var axis: Vector3
	var turn: float = 0.0
	var spin: float = 0.0
	var size: Vector3

var _shreds: Array[Shred] = []
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	name = "Shreds"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-8.0, -1.0, -8.0), Vector3(16.0, 12.0, 16.0))
	var scrap: PrismMesh = PrismMesh.new()
	scrap.size = Vector3(1.0, 1.0, 0.06)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = scrap
	multimesh.instance_count = MOST
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHADER
	material_override = paint
	_dice.seed = 11
	for k: int in MOST:
		_shreds.append(Shred.new())
	_put_all()
	visible = false


## count brandelli attorno a from, uno su cinque del colore other. Misure del modello.
func burst(from: Vector3, count: int, color: Color, other: Color) -> void:
	for k: int in mini(count, MOST):
		var one: Shred = _shreds[k]
		var out: Vector3 = Vector3(_dice.randf_range(-1.0, 1.0), _dice.randf_range(-0.3, 1.0), _dice.randf_range(-1.0, 1.0)).normalized()
		one.at = from + out * _dice.randf_range(0.5, 1.1)
		one.way = out * _dice.randf_range(1.6, 4.4) + Vector3.UP * _dice.randf_range(0.8, 3.0)
		one.axis = Vector3(_dice.randf_range(-1.0, 1.0), _dice.randf_range(-1.0, 1.0), _dice.randf_range(-1.0, 1.0)).normalized()
		one.turn = _dice.randf() * TAU
		one.spin = _dice.randf_range(-9.0, 9.0)
		one.size = Vector3(_dice.randf_range(0.10, 0.30), _dice.randf_range(0.18, 0.55), 0.2)
		one.life = _dice.randf_range(0.9, 1.9)
		one.left = one.life
		multimesh.set_instance_color(k, (other if k % 5 == 0 else color) * _dice.randf_range(0.75, 1.3))
	visible = true
	_put_all()


func advance(seconds: float) -> void:
	if not visible:
		return
	for one: Shred in _shreds:
		if one.left <= 0.0:
			continue
		one.left -= seconds
		one.way = one.way * exp(-DRAG * seconds) + Vector3.DOWN * GRAVITY * seconds
		one.at += one.way * seconds
		one.turn += one.spin * seconds
		if one.at.y < 0.03:      # a terra si posa e non gira più
			one.at.y = 0.03
			one.way = Vector3.ZERO
			one.spin = 0.0
	visible = flying() > 0
	_put_all()


func flying() -> int:
	return _shreds.filter(func(one: Shred) -> bool: return one.left > 0.0).size()


func _put_all() -> void:
	for k: int in MOST:
		var one: Shred = _shreds[k]
		var grown: float = smoothstep(0.0, 0.25, one.left / one.life) if one.left > 0.0 else 0.0
		var turned: Basis = Basis(one.axis, one.turn) if one.left > 0.0 else Basis.IDENTITY
		multimesh.set_instance_transform(k, Transform3D(turned * Basis.from_scale(one.size * grown), one.at))
