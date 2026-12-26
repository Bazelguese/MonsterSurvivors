class_name DuelRubble
extends MultiMeshInstance3D
## Le schegge di terra che saltano dove batte la mano del boss in 3D: sassi veri, a facce piatte, che
## volano, rimbalzano e spariscono. Sono il contorno del colpo: il colpo lo fa il corpo. Quante e di
## che colore lo dice BossBodyData.

const SHADER: Shader = preload("res://shaders/duel_rubble.gdshader")
const MOST: int = 72
const GRAVITY: float = 15.0
const BOUNCE: float = 0.35

## Una scheggia.
class Chip:
	var left: float = 0.0
	var at: Vector3
	var way: Vector3
	var axis: Vector3
	var turn: float = 0.0
	var spin: float = 0.0
	var size: float = 0.1

## Quanto corrono (1 = normale).
var speed: float = 1.0
## A che quota rimbalzano, e quanto sono più grosse e più lontane del solito.
var ground: float = 0.0
var grain: float = 1.0

var _chips: Array[Chip] = []
var _next: int = 0
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	name = "Rubble"
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-40.0, -1.0, -40.0), Vector3(80.0, 20.0, 80.0))
	var stone: PrismMesh = PrismMesh.new()
	stone.size = Vector3(1.0, 0.8, 0.7)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = stone
	multimesh.instance_count = MOST
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHADER
	material_override = paint
	_dice.seed = 7
	for k: int in MOST:
		_chips.append(Chip.new())
		multimesh.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
	visible = false


## count schegge saltano da at; push = verso dove le trascina il colpo (zero = tutto attorno), una su
## quattro del colore tint.
func burst(at: Vector3, count: int, push: Vector3, color: Color, tint: Color) -> void:
	for k: int in mini(count, MOST):
		var chip: Chip = _chips[_next]
		var around: float = _dice.randf() * TAU
		var out: Vector3 = Vector3(cos(around), 0.0, sin(around))
		chip.at = Vector3(at.x, ground + 0.1, at.z) + out * _dice.randf_range(0.2, 0.9) * grain
		chip.way = out * _dice.randf_range(1.2, 4.2) + push * _dice.randf_range(2.0, 6.0) + Vector3.UP * _dice.randf_range(2.5, 7.5)
		chip.way *= sqrt(grain)
		chip.axis = Vector3(_dice.randf_range(-1.0, 1.0), _dice.randf_range(-1.0, 1.0), 0.4).normalized()
		chip.turn = _dice.randf() * TAU
		chip.spin = _dice.randf_range(-14.0, 14.0)
		chip.size = _dice.randf_range(0.06, 0.19) * grain
		chip.left = _dice.randf_range(0.7, 1.2)
		multimesh.set_instance_color(_next, tint if k % 4 == 0 else color * _dice.randf_range(0.8, 1.3))
		_next = (_next + 1) % MOST
	visible = true


## Quante sono ancora in giro.
func flying() -> int:
	return _chips.filter(func(chip: Chip) -> bool: return chip.left > 0.0).size()


func advance(delta: float) -> void:
	if not visible:
		return
	delta *= speed
	var any: bool = false
	for k: int in MOST:
		var chip: Chip = _chips[k]
		if chip.left <= 0.0:
			continue
		chip.left -= delta
		any = true
		chip.way.y -= GRAVITY * delta
		chip.at += chip.way * delta
		chip.turn += chip.spin * delta
		if chip.at.y < ground + chip.size * 0.4 and chip.way.y < 0.0:
			chip.at.y = ground + chip.size * 0.4
			chip.way = Vector3(chip.way.x * 0.5, -chip.way.y * BOUNCE, chip.way.z * 0.5)
			chip.spin *= 0.5
		var shown: float = chip.size * smoothstep(0.0, 0.25, chip.left)
		multimesh.set_instance_transform(k, Transform3D(Basis(chip.axis, chip.turn).scaled(Vector3.ONE * shown), chip.at))
	visible = any
