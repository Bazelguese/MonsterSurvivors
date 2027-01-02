class_name SeekerWater
extends Node3D
## L'acqua nera che il Cercatore rigetta: gocce grosse e scure che volano in arco, qualche vecchio collare in
## mezzo, e dove cadono una chiazza che si allarga e si asciuga. Pezzi low-poly, mai disegni. La muove
## SeekerModel, col suo tempo; misure del modello. Numeri: data/config/seeker_model.tres, "L'acqua nera".

const SHADER: Shader = preload("res://shaders/seeker_water.gdshader")
## I collari che escono con l'acqua sono di cuoio, non bagnati: le schegge del duello.
const RING_SHADER: Shader = preload("res://shaders/duel_rubble.gdshader")
const DROPS: int = 140
const RINGS: int = 10
const SPOTS: int = 40
const GRAVITY: float = 7.0

class Bit:
	var left: float = 0.0
	var life: float = 1.0
	var wait: float = 0.0
	var at: Vector3
	var way: Vector3
	var axis: Vector3 = Vector3.UP
	var turn: float = 0.0
	var spin: float = 0.0
	var size: float = 0.0
	## Chi deve ancora uscire: dove cadrà, in quanto, e di quanto sta fuori dal mezzo della bocca.
	var goal: Vector3
	var flight: float = 1.0
	var aside: Vector3

var config: SeekerModelConfig
## Da dove esce adesso: la bocca si muove mentre rigetta, e ogni goccia parte da dov'è lei in quel momento.
var source: Vector3 = Vector3.ZERO
## Di quanto qualcuno la sposta di lato nell'ultimo tratto (zero = va dritta).
var push: Vector3 = Vector3.ZERO

## Da che parte del volo in poi si sposta.
const PUSHED_FROM: float = 0.55

var _drops: Array[Bit] = []
var _rings: Array[Bit] = []
var _spots: Array[Bit] = []
var _meshes: Array[MultiMesh] = []
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	name = "Water"
	_dice.seed = 7
	var drop: SphereMesh = SphereMesh.new()
	drop.radius = 0.5
	drop.height = 1.0
	drop.radial_segments = 5
	drop.rings = 2
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.20
	ring.outer_radius = 0.28
	ring.rings = 9
	ring.ring_segments = 3
	var spot: CylinderMesh = CylinderMesh.new()
	spot.top_radius = 0.5
	spot.bottom_radius = 0.55
	spot.height = 0.02
	spot.radial_segments = 7
	spot.rings = 0
	_drops = _make(drop, DROPS)
	_rings = _make(ring, RINGS)
	_spots = _make(spot, SPOTS)
	clear()


func _make(mesh: Mesh, count: int) -> Array[Bit]:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = count
	var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
	view.multimesh = many
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.custom_aabb = AABB(Vector3(-8.0, -1.0, -8.0), Vector3(16.0, 10.0, 16.0))
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = RING_SHADER if mesh is TorusMesh else SHADER
	view.material_override = paint
	add_child(view)
	_meshes.append(many)
	var bits: Array[Bit] = []
	for k: int in count:
		bits.append(Bit.new())
		many.set_instance_color(k, (config.ring_colors[k % config.ring_colors.size()] if mesh is TorusMesh else config.water_color * _dice.randf_range(0.7, 1.5)))
	return bits


## Un getto da from a goal (a terra): le prime gocce ci arrivano fra tanti secondi.
func burst(from: Vector3, goal: Vector3, seconds: float) -> void:
	source = from
	push = Vector3.ZERO
	_throw(_drops, config.water_drops, from, goal, seconds, Vector2(0.09, 0.26), 0.34)
	_throw(_rings, config.water_rings, from, goal, seconds, Vector2(0.55, 0.8), 0.22)
	visible = true


func _throw(bits: Array[Bit], count: int, from: Vector3, goal: Vector3, seconds: float, sizes: Vector2, span: float) -> void:
	for one: Bit in bits:
		if count <= 0:
			return
		if one.left > 0.0:
			continue
		count -= 1
		one.wait = _dice.randf() * span
		var spread: Vector3 = Vector3(_dice.randfn(0.0, 0.20), 0.0, _dice.randfn(0.0, 0.26))
		var flight: float = seconds * _dice.randf_range(0.92, 1.12)
		one.aside = Vector3(_dice.randfn(0.0, 0.10), _dice.randfn(0.0, 0.12), 0.0)
		one.goal = goal + spread
		one.flight = flight
		_leave(one, from)
		one.life = flight + one.wait + 0.05
		one.left = one.life
		one.axis = Vector3(_dice.randf_range(-1.0, 1.0), _dice.randf_range(-1.0, 1.0), _dice.randf_range(-1.0, 1.0)).normalized()
		one.turn = _dice.randf() * TAU
		one.spin = _dice.randf_range(-9.0, 9.0)
		one.size = _dice.randf_range(sizes.x, sizes.y)


func _leave(one: Bit, from: Vector3) -> void:
	one.at = from + one.aside
	one.way = (one.goal - one.at) / one.flight + Vector3.UP * GRAVITY * one.flight * 0.5


## Ha sbattuto contro qualcosa: quello che è in volo rimbalza indietro e ricade lì davanti, il resto cade corto.
func halt() -> void:
	for bits: Array[Bit] in [_drops, _rings] as Array[Array]:
		for one: Bit in bits:
			if one.left <= 0.0 or one.at.y <= 0.05:
				continue
			if one.wait > 0.0:
				one.goal = source.lerp(one.goal, _dice.randf_range(0.45, 0.8)) * Vector3(1.0, 0.0, 1.0)
				continue
			one.way = Vector3(-one.way.x * _dice.randf_range(0.1, 0.45) + _dice.randfn(0.0, 0.7), _dice.randf_range(0.4, 2.2), -one.way.z * _dice.randf_range(0.1, 0.45) + _dice.randfn(0.0, 0.5))
			# Il tempo di ricadere.
			one.left = maxf(one.left, 1.4)
			one.flight = INF


func advance(seconds: float) -> void:
	if not visible:
		return
	_fly(_drops, seconds, true)
	_fly(_rings, seconds, false)
	for one: Bit in _spots:
		one.left = maxf(one.left - seconds, 0.0)
	visible = flying() > 0
	_put_all()


func _fly(bits: Array[Bit], seconds: float, splashes: bool) -> void:
	for one: Bit in bits:
		if one.left <= 0.0:
			continue
		if one.wait > 0.0:
			one.wait -= seconds
			one.left -= seconds
			_leave(one, source)
			continue
		if splashes or one.at.y > 0.05:
			one.left -= seconds if splashes else 0.0
			one.way += Vector3.DOWN * GRAVITY * seconds
			if push != Vector3.ZERO and one.left < one.flight * (1.0 - PUSHED_FROM) + 0.05:
				one.at += push * (seconds / (one.flight * (1.0 - PUSHED_FROM)))
			one.at += one.way * seconds
			one.turn += one.spin * seconds
		else:       # un collare a terra resta lì un po', poi affonda nella chiazza
			one.left = minf(one.left, 1.2) - seconds
		if one.at.y > 0.03:
			continue
		one.at.y = 0.03
		if splashes:
			_splash(one.at, one.size)
			one.left = 0.0
		elif one.spin != 0.0:
			one.spin = 0.0
			one.axis = Vector3.RIGHT
			one.turn = 0.0


func _splash(at: Vector3, size: float) -> void:
	var oldest: Bit = _spots[0]
	for one: Bit in _spots:
		if one.left < oldest.left:
			oldest = one
	oldest.at = Vector3(at.x, 0.012 + _dice.randf() * 0.006, at.z)
	oldest.size = size * _dice.randf_range(1.8, 3.4)
	oldest.life = config.water_dries
	oldest.left = oldest.life
	oldest.turn = _dice.randf() * TAU


func flying() -> int:
	var count: int = 0
	for bits: Array[Bit] in [_drops, _rings, _spots] as Array[Array]:
		count += bits.filter(func(one: Bit) -> bool: return one.left > 0.0).size()
	return count


func clear() -> void:
	for bits: Array in [_drops, _rings, _spots]:
		for one: Bit in bits:
			one.left = 0.0
	visible = false
	_put_all()


func _put_all() -> void:
	for k: int in DROPS:
		var one: Bit = _drops[k]
		var shown: float = one.size * float(one.left > 0.0 and one.wait <= 0.0)
		var along: Basis = Basis.looking_at(one.way, Vector3.RIGHT) if one.way.length_squared() > 0.01 else Basis.IDENTITY
		_meshes[0].set_instance_transform(k, Transform3D(along * Basis.from_scale(Vector3(0.8, 0.8, 1.0 + one.way.length() * 0.28) * shown), one.at))
	for k: int in RINGS:
		var one: Bit = _rings[k]
		var shown: float = one.size * float(one.left > 0.0 and one.wait <= 0.0) * smoothstep(0.0, 0.3, one.left)
		_meshes[1].set_instance_transform(k, Transform3D(Basis(one.axis, one.turn) * Basis.from_scale(Vector3.ONE * shown), one.at))
	for k: int in SPOTS:
		var one: Bit = _spots[k]
		var grown: float = (1.0 - exp(-(one.life - one.left) * 14.0)) * smoothstep(0.0, 0.5, one.left / one.life) if one.left > 0.0 else 0.0
		_meshes[2].set_instance_transform(k, Transform3D(Basis(Vector3.UP, one.turn) * Basis.from_scale(Vector3(one.size * grown, 1.0, one.size * grown)), one.at))
