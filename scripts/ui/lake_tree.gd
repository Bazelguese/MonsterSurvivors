class_name LakeTree
extends RefCounted
## L'albero morto del lago delle domande: tronco storto, radici, rami a caso (sempre gli stessi, dal seme)
## e un ramo lungo e basso da cui pendono le sciarpe.

const SIDES: int = 6
const PARTS: int = 5
## Il tronco e il ramo delle sciarpe, dal piede dell'albero.
const TRUNK: Array[Vector3] = [Vector3.ZERO, Vector3(-0.12, 1.1, 0.0), Vector3(0.06, 2.3, 0.1), Vector3(-0.35, 3.6, 0.0), Vector3(-0.75, 4.7, 0.0)]
const THICK: Array[float] = [0.42, 0.30, 0.25, 0.21, 0.17]
const BRANCH: Array[Vector3] = [Vector3(-0.35, 3.6, 0.0), Vector3(-1.2, 4.15, 0.1), Vector3(-2.2, 4.52, 0.2), Vector3(-3.3, 4.62, 0.25), Vector3(-4.4, 4.52, 0.25), Vector3(-5.5, 4.28, 0.2), Vector3(-6.4, 4.22, 0.2), Vector3(-7.0, 4.02, 0.2)]
const BRANCH_THICK: Vector2 = Vector2(0.17, 0.02)
## I rami grossi in cima: da quale punto del tronco, verso dove, lunghi e grossi quanto.
const CROWN: Array[Array] = [
	[4, Vector3(-0.5, 1.0, 0.0), 2.2, 0.15], [4, Vector3(0.7, 0.8, 0.1), 2.3, 0.13],
	[3, Vector3(1.0, 0.7, -0.1), 2.1, 0.12], [2, Vector3(1.0, 0.45, 0.1), 1.5, 0.08]]

var _tool: SurfaceTool = SurfaceTool.new()
var _dice: RandomNumberGenerator = RandomNumberGenerator.new()


## La forma, col piede nell'origine.
func grow(seed_value: int) -> Mesh:
	_dice.seed = seed_value
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in TRUNK.size() - 1:
		_limb(TRUNK[k], TRUNK[k + 1], THICK[k], THICK[k + 1])
	for k: int in SIDES:
		var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * k / SIDES + 0.3)
		_limb(way * 0.2 + Vector3.UP * 0.5, way + Vector3.UP * 0.05, 0.17, 0.04)
	var last: int = BRANCH.size() - 1
	for k: int in last:
		_limb(BRANCH[k], BRANCH[k + 1], lerpf(BRANCH_THICK.x, BRANCH_THICK.y, float(k) / last), lerpf(BRANCH_THICK.x, BRANCH_THICK.y, float(k + 1) / last))
		if k > 0:
			_twig(BRANCH[k], Vector3(-0.5, 0.9, _dice.randf_range(-0.3, 0.3)).normalized(), 1.25 - k * 0.1, 0.055, 1)
	for one: Array in CROWN:
		_twig(TRUNK[one[0]], (one[1] as Vector3).normalized(), one[2], one[3], 3)
	return _tool.commit()


## Il punto del ramo delle sciarpe a questa x, dal piede dell'albero.
static func hook(x: float) -> Vector3:
	for k: int in BRANCH.size() - 1:
		if x <= BRANCH[k].x and x >= BRANCH[k + 1].x:
			return BRANCH[k].lerp(BRANCH[k + 1], (BRANCH[k].x - x) / (BRANCH[k].x - BRANCH[k + 1].x))
	return BRANCH[0] if x > BRANCH[0].x else BRANCH[-1]


func _limb(from: Vector3, to: Vector3, thick: float, thin: float) -> void:
	var way: Vector3 = (to - from).normalized()
	var side: Vector3 = way.cross(Vector3(0.3, 0.1, 1.0)).normalized()
	for k: int in SIDES:
		var one: Vector3 = side.rotated(way, TAU * k / SIDES)
		var two: Vector3 = side.rotated(way, TAU * (k + 1) / SIDES)
		for corner: Array in [[from, one, thick], [to, one, thin], [from, two, thick], [from, two, thick], [to, one, thin], [to, two, thin]]:
			_tool.set_normal(corner[1])
			_tool.add_vertex(corner[0] + corner[1] * corner[2])


# Un ramo che si storce e ne butta altri più piccoli.
func _twig(from: Vector3, way: Vector3, long: float, thick: float, deeper: int) -> void:
	for k: int in PARTS:
		way = (way + Vector3(_dice.randf_range(-0.22, 0.22), _dice.randf_range(-0.12, 0.16), _dice.randf_range(-0.16, 0.16))).normalized()
		var to: Vector3 = from + way * long / PARTS
		_limb(from, to, lerpf(thick, thick * 0.55, float(k) / PARTS), lerpf(thick, thick * 0.55, float(k + 1) / PARTS))
		from = to
		if deeper > 0 and k > 0 and _dice.randf() < 0.75:
			var turn: float = _dice.randf_range(0.5, 1.1) * (1.0 if _dice.randf() < 0.5 else -1.0)
			var aside: Vector3 = way.rotated(Vector3.BACK, turn).rotated(Vector3.UP, _dice.randf_range(-0.6, 0.6))
			_twig(from, aside, long * _dice.randf_range(0.42, 0.62), thick * 0.45 * (1.0 - k * 0.1), deeper - 1)
	if deeper > 0:
		_twig(from, way, long * 0.55, thick * 0.5, deeper - 1)
