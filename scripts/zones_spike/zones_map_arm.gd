class_name ZonesMapArm
extends RefCounted
## Prende un braccio al modello vero del domatore, vestito com'è, e lo stende: polso, guanto, manica
## sono quelli della partita. La mano ha due pose: indica (le dita si chiudono, l'indice resta teso) o
## regge il libro da sotto (il pollice gira attorno al bordo e si posa sulla pagina). Indice e pollice
## nuovi sono fatti con la stoffa del guanto. Il braccio va verso +z, il dorso guarda in su; l'origine è la punta dell'indice, o il polso.
## Lo usa ZonesMapHand. Misure: data/config/zones_map.tres, "Mano".

const CONFIG: ZonesMapConfig = preload("res://data/config/zones_map.tres")

## Un vertice steso, col polso nell'origine, nelle misure del modello.
class Knot:
	var at: Vector3
	var normal: Vector3
	var spot: Vector2

var _corners: Array[Knot] = []
## Di chi è ogni triangolo: 0 = mano, 1 = avambraccio, 2 = braccio. Tre vertici l'uno.
var _parts: PackedInt32Array = PackedInt32Array()
var _tool: SurfaceTool = SurfaceTool.new()
var _tip: Vector3 = Vector3.ZERO


## whole = tutta la manica; se no solo mano e avambraccio (basta per l'ombra: intera spegnerebbe mezza pagina).
static func of(model: TamerModel, side: String, points: bool, whole: bool = true) -> ArrayMesh:
	return ZonesMapArm.new()._build(model, side, points, whole)


func _build(model: TamerModel, side: String, points: bool, whole: bool) -> ArrayMesh:
	_take(model, side)
	_tip = _index_line()[-1] if points else Vector3.ZERO
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var thumb: Dictionary[int, bool] = {}
	if not points:
		thumb = _thumb()
	for k: int in _parts.size():
		if thumb.has(k) or _parts[k] == 2 and not (whole and _is_plain(k)):
			continue
		var bent: bool = points and _parts[k] == 0 and range(3).any(func(n: int) -> bool: return -_corners[k * 3 + n].at.z > CONFIG.knuckle)
		_add(k, bent, 0.0)
	# Per arrivare in cima alla pagina il braccio è corto: la manica continua, un pezzo dentro l'altro.
	for piece: int in range(1, (CONFIG.sleeve_pieces if whole else 0) + 1):
		for k: int in _parts.size():
			if _parts[k] == 2 and _is_plain(k):
				_add(k, false, CONFIG.sleeve_step * piece)
	if points:
		_add_finger(_index_line(), [0.36, 0.38, 0.34, 0.24], _knuckles().size.x * 0.5)
	else:
		_add_finger(CONFIG.thumb_line, [0.8, 0.72, 0.6, 0.53, 0.5, 0.34], _knuckles().size.x * 0.5)
	return _tool.commit()


# --- Dal modello --------------------------------------------------------------------------------------

func _take(model: TamerModel, side: String) -> void:
	var body: MeshInstance3D = model.body()
	var skeleton: Skeleton3D = body.get_node(body.skeleton) as Skeleton3D
	var wrist: Vector3 = skeleton.get_bone_global_rest(skeleton.find_bone("hand" + side)).origin
	var elbow: Vector3 = skeleton.get_bone_global_rest(skeleton.find_bone("fore" + side)).origin
	# Lungo il braccio +z; il pollice, che nel modello sta davanti, a sinistra per la destra e viceversa.
	var along: Vector3 = wrist.direction_to(elbow)
	var ahead: Vector3 = Vector3.FORWARD if side == "R" else Vector3.BACK
	var turn: Basis = Basis(ahead, along.cross(ahead), along).transposed()
	var part_of: Dictionary[int, int] = {}
	for k: int in body.skin.get_bind_count():
		var called: String = body.skin.get_bind_name(k)
		if called.is_empty():
			called = skeleton.get_bone_name(body.skin.get_bind_bone(k))
		var part: int = ["hand" + side, "fore" + side, "arm" + side].find(called)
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


# Manica liscia: mantelline, spallacci e piume lassù resterebbero appesi a niente.
func _is_plain(triangle: int) -> bool:
	for n: int in 3:
		var at: Vector3 = _corners[triangle * 3 + n].at
		if Vector2(at.x, at.y).length() > CONFIG.sleeve_plain:
			return false
	return true


# --- La posa -----------------------------------------------------------------------------------------

func _add(triangle: int, bent: bool, further: float) -> void:
	var spots: PackedVector3Array = PackedVector3Array()
	for n: int in 3:
		var at: Vector3 = _corners[triangle * 3 + n].at
		if _parts[triangle] == 2:
			# La manica vera si allarga verso la spalla: qui cresce piano e di continuo, se no farebbe i gradini.
			var wide: float = (1.0 + CONFIG.sleeve_wider * (at.z + further)) / lerpf(1.0, 1.18, clampf(at.z * 4.0 - 1.0, 0.0, 1.0))
			at = Vector3(at.x * wide, at.y * wide, at.z + further)
		spots.append(((_bend(at) if bent else at) - _tip) * CONFIG.arm_size)
	var flat: Vector3 = (spots[2] - spots[0]).cross(spots[1] - spots[0]).normalized()
	for n: int in 3:
		_tool.set_normal(flat if bent else _corners[triangle * 3 + n].normal)
		_tool.set_uv(_corners[triangle * 3 + n].spot)
		_tool.add_vertex(spots[n])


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


# Il pollice del modello: il pezzo cucito a parte che arriva più vicino a dove sta la sua punta.
func _thumb() -> Dictionary[int, bool]:
	var pieces: Dictionary[Vector3i, int] = {}
	var piece_of: PackedInt32Array = PackedInt32Array(range(_parts.size()))
	# Due triangoli con un vertice in comune sono dello stesso pezzo.
	var changed: bool = true
	while changed:
		changed = false
		for k: int in _parts.size():
			if _parts[k] != 0:
				continue
			for n: int in 3:
				var spot: Vector3i = Vector3i((_corners[k * 3 + n].at * 5000.0).round())
				var least: int = mini(piece_of[k], pieces.get(spot, piece_of[k]))
				if least != piece_of[k] or pieces.get(spot, -1) != least:
					piece_of[k] = least
					pieces[spot] = least
					changed = true
	var best: int = -1
	var near: float = INF
	for k: int in _parts.size():
		if _parts[k] == 0:
			for n: int in 3:
				var far: float = _corners[k * 3 + n].at.distance_to(CONFIG.thumb_tip)
				if far < near:
					near = far
					best = piece_of[k]
	var found: Dictionary[int, bool] = {}
	for k: int in _parts.size():
		if _parts[k] == 0 and piece_of[k] == best:
			found[k] = true
	return found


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
		_tool.add_vertex((spots[n] - _tip) * CONFIG.arm_size)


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
