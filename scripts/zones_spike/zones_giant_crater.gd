class_name ZonesGiantCrater
extends MultiMeshInstance3D
## La terra che si spacca dove batte la mano del gigante in 3D: lastre che saltano su attorno alla mano,
## inclinate in fuori, e restano finché resta lei; poi ricadono. Le mette ZonesGiantBody; le misure sono
## in BossBodyData, gruppo "Nella tana".

const SHADER: Shader = preload("res://shaders/duel_rubble.gdshader")
const MOST: int = 48
## In quanti secondi saltano su e ricadono.
const UP_SECONDS: float = 0.1
const DOWN_SECONDS: float = 0.6
## Quanto stanno inclinate in fuori, in gradi: da, a.
## Quanto è largo il varco (coseno).
const SPARED: float = 0.35
const TILT: Vector2 = Vector2(20.0, 48.0)


## Una lastra.
class Slab:
	var at: Vector3
	var turn: Basis
	var size: Vector3
	var born: float = 0.0
	var leaves: float = -1.0


## Da questa parte non se ne alzano (zero = tutt'attorno).
var spare: Vector2 = Vector2.ZERO
var _slabs: Array[Slab] = []
var _next: int = 0
var _clock: float = 0.0
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	name = "Crater"
	top_level = true
	global_transform = Transform3D.IDENTITY
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var stone: PrismMesh = PrismMesh.new()
	stone.size = Vector3.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = stone
	multimesh.instance_count = MOST
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHADER
	material_override = paint
	_dice.seed = 11
	for k: int in MOST:
		_slabs.append(Slab.new())
		multimesh.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
	visible = false


## count lastre attorno ad at, a distanza radius; restano seconds secondi (0 = finché non si chiama close).
func open(terrain: TerrainData, at: Vector2, radius: float, count: int, height: float, color: Color, seconds: float = 0.0) -> void:
	custom_aabb = AABB(TerrainData.ground(terrain, at) - Vector3.ONE * 30.0, Vector3.ONE * 60.0)
	for k: int in mini(count, MOST):
		var slab: Slab = _slabs[_next]
		var around: float = TAU * (k + _dice.randf_range(-0.3, 0.3)) / count
		var out: Vector2 = Vector2.from_angle(around)
		if spare != Vector2.ZERO and out.dot(spare) > SPARED:
			continue
		slab.at = TerrainData.ground(terrain, at + out * radius * _dice.randf_range(0.88, 1.15))
		var tall: float = height * _dice.randf_range(0.55, 1.0)
		slab.size = Vector3(tall * _dice.randf_range(0.8, 1.5), tall, tall * _dice.randf_range(0.35, 0.6))
		# Di piatto verso la mano, e pendente in fuori.
		var side: Vector3 = Vector3(-out.y, 0.0, out.x)
		slab.turn = Basis(side, -deg_to_rad(_dice.randf_range(TILT.x, TILT.y))) * Basis(side, Vector3.UP, side.cross(Vector3.UP)) * Basis(Vector3.BACK, _dice.randf_range(-0.35, 0.35))
		slab.born = _clock
		slab.leaves = _clock + seconds if seconds > 0.0 else INF
		multimesh.set_instance_color(_next, color * _dice.randf_range(0.8, 1.25))
		_next = (_next + 1) % MOST
	visible = true


## Le lastre che sono su ricadono.
func close() -> void:
	for slab: Slab in _slabs:
		if slab.leaves == INF:
			slab.leaves = _clock


## Quante se ne vedono.
func standing() -> int:
	return _slabs.filter(func(slab: Slab) -> bool: return _share(slab) > 0.01).size()


func advance(sim: float) -> void:
	if not visible:
		return
	_clock += sim
	var any: bool = false
	for k: int in MOST:
		var slab: Slab = _slabs[k]
		var share: float = _share(slab)
		any = any or share > 0.0
		# Mezza lastra resta sotto terra; ricadendo ci torna tutta.
		multimesh.set_instance_transform(k, Transform3D(slab.turn.scaled_local(slab.size * (1.0 if share > 0.0 else 0.0)), slab.at + slab.turn.y * slab.size.y * (share - 0.75)))
	visible = any


func _share(slab: Slab) -> float:
	if slab.leaves < 0.0:
		return 0.0
	var up: float = clampf((_clock - slab.born) / UP_SECONDS, 0.02, 1.0)
	return ease(up, 0.4) * (1.0 - smoothstep(0.0, DOWN_SECONDS, _clock - slab.leaves))
