class_name ZonesMapGlove
extends RefCounted
## Il puntatore della mappa: la mano destra del modello vero del domatore, col guanto che indossa, tagliata
## al polsino e chiusa dietro. Le dita si chiudono e l'indice, fatto con la stoffa del guanto, resta teso.
## Il braccio va verso +z, il dorso guarda in su, l'origine è la punta dell'indice. Lo usa ZonesMapHand.
## Misure: data/config/zones_map.tres, "Mano".

const CONFIG: ZonesMapConfig = preload("res://data/config/zones_map.tres")

## Un vertice steso, col polso nell'origine, nelle misure del modello.
class Knot:
	var at: Vector3
	var normal: Vector3
	var spot: Vector2

var _corners: Array[Knot] = []
## Di chi è ogni triangolo: 0 = mano, 1 = avambraccio. Tre vertici l'uno.
var _parts: PackedInt32Array = PackedInt32Array()
## Il bordo del taglio, a coppie.
var _rim: Array[Knot] = []
var _tool: SurfaceTool = SurfaceTool.new()
var _tip: Vector3 = Vector3.ZERO


static func of(model: TamerModel) -> ArrayMesh:
	return ZonesMapGlove.new()._build(model)


func _build(model: TamerModel) -> ArrayMesh:
	_take(model)
	_tip = _index_line()[-1]
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in _parts.size():
		_add([_corners[k * 3], _corners[k * 3 + 1], _corners[k * 3 + 2]], _parts[k] == 0)
	_close()
	_add_finger(_index_line(), [0.36, 0.38, 0.34, 0.24], _knuckles().size.x * 0.5)
	for n: int in 3:
		_add_finger(_curled_line(n), [0.3, 0.34, 0.33, 0.31, 0.26], _knuckles().size.x * 0.5)
	# Il polso: nella partita lo nasconde il polsino, da qui si vedrebbe un vuoto.
	_add_finger(PackedVector3Array([Vector3(0.0, 0.0, -0.03), Vector3(0.0, 0.0, 0.04), Vector3(0.0, 0.0, CONFIG.cuff - 0.01)]), [0.6, 0.68, 0.68], _knuckles().size.x * 0.5)
	return _tool.commit()


# --- Dal modello --------------------------------------------------------------------------------------

func _take(model: TamerModel) -> void:
	var body: MeshInstance3D = model.body()
	var skeleton: Skeleton3D = body.get_node(body.skeleton) as Skeleton3D
	var wrist: Vector3 = skeleton.get_bone_global_rest(skeleton.find_bone("handR")).origin
	var elbow: Vector3 = skeleton.get_bone_global_rest(skeleton.find_bone("foreR")).origin
	# Lungo il braccio +z; il pollice, che nel modello sta davanti, a sinistra.
	var along: Vector3 = wrist.direction_to(elbow)
	var ahead: Vector3 = Vector3.FORWARD
	var turn: Basis = Basis(ahead, along.cross(ahead), along).transposed()
	var part_of: Dictionary[int, int] = {}
	for k: int in body.skin.get_bind_count():
		var called: String = body.skin.get_bind_name(k)
		if called.is_empty():
			called = skeleton.get_bone_name(body.skin.get_bind_bone(k))
		var part: int = ["handR", "foreR"].find(called)
		if part >= 0:
			part_of[k] = part
	var arrays: Array = body.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var spots: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var each: int = bones.size() / points.size()
	for k: int in range(0, index.size(), 3):
		var part: int = 9
		for n: int in 3:
			part = mini(part, _strongest(bones, weights, index[k + n] * each, each, part_of)) if part >= 0 else -1
		if part < 0:
			continue
		_parts.append(part)
		for n: int in 3:
			var corner: Knot = Knot.new()
			corner.at = turn * (points[index[k + n]] - wrist)
			corner.normal = turn * normals[index[k + n]]
			corner.spot = spots[index[k + n]]
			_corners.append(corner)


# La parte del braccio dell'osso che conta di più per quel vertice; -1 = non è del braccio.
static func _strongest(bones: PackedInt32Array, weights: PackedFloat32Array, from: int, each: int, part_of: Dictionary[int, int]) -> int:
	var best: int = from
	for k: int in range(from, from + each):
		if weights[k] > weights[best]:
			best = k
	return part_of.get(bones[best], -1)


# --- La posa -----------------------------------------------------------------------------------------

# Un triangolo, tagliato al polsino; quello che passa per il taglio si ricorda, per chiuderlo.
func _add(corners: Array[Knot], of_hand: bool) -> void:
	var kept: Array[Knot] = []
	var edge: Array[Knot] = []
	for n: int in 3:
		var here: Knot = corners[n]
		var next: Knot = corners[(n + 1) % 3]
		if here.at.z <= CONFIG.cuff:
			kept.append(here)
		if (here.at.z <= CONFIG.cuff) != (next.at.z <= CONFIG.cuff):
			var share: float = inverse_lerp(here.at.z, next.at.z, CONFIG.cuff)
			var cut: Knot = Knot.new()
			cut.at = here.at.lerp(next.at, share)
			cut.normal = here.normal.lerp(next.normal, share).normalized()
			cut.spot = here.spot.lerp(next.spot, share)
			kept.append(cut)
			edge.append(cut)
	if edge.size() == 2:
		_rim.append_array(edge)
	var bent: bool = of_hand and kept.any(func(knot: Knot) -> bool: return -knot.at.z > CONFIG.knuckle)
	for n: int in range(1, kept.size() - 1):
		var three: Array[Knot] = [kept[0], kept[n], kept[n + 1]]
		var spots: PackedVector3Array = PackedVector3Array()
		for knot: Knot in three:
			spots.append(((_bend(knot.at) if bent else knot.at) - _tip) * CONFIG.hand_size)
		var flat: Vector3 = (spots[2] - spots[0]).cross(spots[1] - spots[0]).normalized()
		for k: int in 3:
			_tool.set_normal(flat if bent else three[k].normal)
			_tool.set_uv(three[k].spot)
			_tool.add_vertex(spots[k])


# Il fondo del polsino: senza, da dietro si vedrebbe un guanto vuoto.
func _close() -> void:
	var middle: Vector3 = Vector3.ZERO
	for knot: Knot in _rim:
		middle += knot.at / _rim.size()
	for k: int in range(0, _rim.size(), 2):
		var one: Knot = _rim[k]
		var two: Knot = _rim[k + 1]
		if (one.at - middle).cross(two.at - middle).z > 0.0:
			one = two
			two = _rim[k]
		for spot: Array in [[middle, one.spot], [one.at, one.spot], [two.at, two.spot]]:
			_tool.set_normal(Vector3.BACK)
			_tool.set_uv(spot[1])
			_tool.add_vertex(((spot[0] as Vector3) - _tip) * CONFIG.hand_size)


# Le dita si chiudono sotto il palmo, dalle nocche in poi.
func _bend(at: Vector3) -> Vector3:
	var past: float = -at.z - CONFIG.knuckle
	if past <= 0.0:
		return at
	var most: float = deg_to_rad(CONFIG.fist_degrees)
	var turn: float = minf(past / CONFIG.finger_length, 1.1) * most
	var wide: float = CONFIG.finger_length / most
	return Vector3(at.x, -wide * (1.0 - cos(turn)) + at.y * cos(turn), -CONFIG.knuckle - wide * sin(turn) - at.y * sin(turn))


# Da dove a dove va l'indice: dalla parte del pollice, alla misura di questo guanto.
func _index_line() -> PackedVector3Array:
	var box: AABB = _knuckles()
	var x: float = box.position.x + box.size.x * 0.24
	var y: float = box.get_center().y
	return PackedVector3Array([
		Vector3(x, y, -CONFIG.knuckle + 0.03), Vector3(x, y + 0.004, -CONFIG.knuckle - 0.02),
		Vector3(x + 0.002, y + 0.003, -CONFIG.knuckle - CONFIG.index_length * 0.55), Vector3(x + 0.004, y - 0.006, -CONFIG.knuckle - CONFIG.index_length)])


# Le altre tre dita, chiuse sotto il palmo: seguono la piega della mano, un po' più in fuori.
func _curled_line(finger: int) -> PackedVector3Array:
	var box: AABB = _knuckles()
	var x: float = box.position.x + box.size.x * (0.47 + 0.22 * finger)
	var line: PackedVector3Array = PackedVector3Array()
	for far: float in [-0.02, 0.0, 0.3, 0.6, 0.95]:
		line.append(_bend(Vector3(x, box.get_center().y + 0.004, -CONFIG.knuckle - far * CONFIG.finger_length * (1.0 - 0.07 * finger))))
	return line


# Quanto è grande la mano all'altezza delle nocche.
func _knuckles() -> AABB:
	var box: AABB = AABB()
	var first: bool = true
	for k: int in _parts.size():
		for n: int in 3:
			var at: Vector3 = _corners[k * 3 + n].at
			if _parts[k] != 0 or absf(-at.z - CONFIG.knuckle) > 0.02 or absf(at.x) > 0.075:
				continue
			box = AABB(at, Vector3.ZERO) if first else box.expand(at)
			first = false
	return box


# Un dito nuovo lungo quella linea; radii in parti di mezza mano.
func _add_finger(line: PackedVector3Array, radii: Array[float], wide: float) -> void:
	var rings: Array[PackedVector3Array] = []
	for k: int in line.size():
		var way: Vector3 = line[maxi(k - 1, 0)].direction_to(line[mini(k + 1, line.size() - 1)])
		var side: Vector3 = Vector3.RIGHT.slide(way).normalized()
		var over: Vector3 = side.cross(way)
		var ring: PackedVector3Array = PackedVector3Array()
		for n: int in 6:
			ring.append(line[k] + (side * cos(TAU * n / 6.0) + over * sin(TAU * n / 6.0)) * wide * radii[k])
		rings.append(ring)
	var last: int = rings.size() - 1
	for k: int in last:
		for n: int in 6:
			var next: int = (n + 1) % 6
			_skin([rings[k][n], rings[k][next], rings[k + 1][n]], [k, k, k + 1], [n, n + 1, n], last)
			_skin([rings[k][next], rings[k + 1][next], rings[k + 1][n]], [k, k + 1, k + 1], [n + 1, n + 1, n], last)
	var end: Vector3 = line[-1] + line[-2].direction_to(line[-1]) * wide * 0.12
	for n: int in 6:
		_skin([rings[-1][n], rings[-1][(n + 1) % 6], end], [last, last, last], [n, n + 1, n], last)


# Un triangolo di un dito nuovo, con la stoffa del dorso del guanto: sulle dita ci sono dipinte le righe
# fra un dito e l'altro. along e around dicono a che punto del dito sta ogni vertice.
func _skin(spots: Array[Vector3], along: Array[int], around: Array[int], last: int) -> void:
	var flat: Vector3 = (spots[2] - spots[0]).cross(spots[1] - spots[0]).normalized()
	var backs: PackedVector3Array = PackedVector3Array()
	for n: int in 3:
		backs.append(Vector3((around[n] - 3) * 0.008, 0.03, lerpf(-CONFIG.knuckle * 0.2, -CONFIG.knuckle * 0.95, float(along[n]) / last)))
	var best: int = _nearest((backs[0] + backs[1] + backs[2]) / 3.0)
	for n: int in 3:
		_tool.set_normal(flat)
		_tool.set_uv(_spot_on(best, backs[n]))
		_tool.add_vertex((spots[n] - _tip) * CONFIG.hand_size)


func _nearest(at: Vector3) -> int:
	var best: int = 0
	var near: float = INF
	for k: int in _parts.size():
		if _parts[k] == 0:
			var far: float = at.distance_squared_to((_corners[k * 3].at + _corners[k * 3 + 1].at + _corners[k * 3 + 2].at) / 3.0)
			if far < near:
				near = far
				best = k
	return best


func _spot_on(triangle: int, at: Vector3) -> Vector2:
	var a: Knot = _corners[triangle * 3]
	var b: Knot = _corners[triangle * 3 + 1]
	var c: Knot = _corners[triangle * 3 + 2]
	var share: Vector3 = Geometry3D.get_triangle_barycentric_coords(at, a.at, b.at, c.at).clamp(Vector3.ZERO, Vector3.ONE)
	share /= maxf(share.x + share.y + share.z, 0.001)
	return a.spot * share.x + b.spot * share.y + c.spot * share.z
