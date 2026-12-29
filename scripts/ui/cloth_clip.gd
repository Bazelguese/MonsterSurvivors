class_name ClothClip
extends RefCounted
## Per le prove: quante volte il corpo del domatore in 3D attraversa la sua stoffa (le gambe il
## cappotto, le braccia la sciarpa). Rifà il corpo com'è adesso (ossa e pesi del modello) e conta gli
## spigoli dell'uno che bucano le facce dell'altra, nei due versi.

## Il lato di una casella della griglia, in unità.
const CELL: float = 0.05
const NOTHING: PackedInt32Array = []

var _skeleton: Skeleton3D
var _points: PackedVector3Array
var _joints: PackedInt32Array
var _amounts: PackedFloat32Array
var _binds: Array[Transform3D] = []
var _bones: PackedInt32Array
var _body_edges: PackedInt32Array
var _body: PackedInt32Array
var _cloth_edges: PackedInt32Array
var _cloth: PackedInt32Array
var _used: PackedInt32Array


## Un triangolo è del corpo se almeno share del suo peso è di quelle ossa.
func setup(skeleton: Skeleton3D, mesh: MeshInstance3D, cloth: Array[String], body: Array[String], share: float) -> void:
	_skeleton = skeleton
	var arrays: Array = mesh.mesh.surface_get_arrays(0)
	_points = arrays[Mesh.ARRAY_VERTEX]
	_joints = arrays[Mesh.ARRAY_BONES]
	_amounts = arrays[Mesh.ARRAY_WEIGHTS]
	for k: int in mesh.skin.get_bind_count():
		_binds.append(mesh.skin.get_bind_pose(k))
		var bone: int = mesh.skin.get_bind_bone(k)
		_bones.append(bone if bone >= 0 else skeleton.find_bone(mesh.skin.get_bind_name(k)))
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var used: Dictionary[int, bool] = {}
	var body_edges: Dictionary[Vector2i, bool] = {}
	var cloth_edges: Dictionary[Vector2i, bool] = {}
	for t: int in range(0, index.size(), 3):
		var of_cloth: float = 0.0
		var of_body: float = 0.0
		for j: int in 3:
			of_cloth += _share(index[t + j], cloth)
			of_body += _share(index[t + j], body)
		if of_cloth < 1.0 and of_body < 3.0 * share:
			continue
		for j: int in 3:
			var a: int = index[t + j]
			var b: int = index[t + (j + 1) % 3]
			used[a] = true
			if of_cloth >= 1.0:
				_cloth.append(a)
				cloth_edges[Vector2i(mini(a, b), maxi(a, b))] = true
			else:
				_body.append(a)
				body_edges[Vector2i(mini(a, b), maxi(a, b))] = true
	_body_edges = _flat(body_edges)
	_cloth_edges = _flat(cloth_edges)
	_used = PackedInt32Array(used.keys())


## Dove (rispetto al bacino, da fermo in piedi) e quali ossa: l'ultimo conto.
var spots: Array[String] = []
## Chi piega la coscia ad angolo retto (in ginocchio, seduto) la fa uscire dalla piega dell'anca, come in un
## cappotto vero: più vicino di così all'anca non conta (0 = conta tutto).
var fold: float = 0.0


## Quanti spigoli attraversano adesso.
func count() -> int:
	var poses: Array[Transform3D] = []
	for k: int in _binds.size():
		poses.append(_skeleton.get_bone_global_pose(_bones[k]) * _binds[k])
	var now: PackedVector3Array = PackedVector3Array()
	now.resize(_points.size())
	for k: int in _used:
		var spot: Vector3 = Vector3.ZERO
		for j: int in 4:
			var amount: float = _amounts[k * 4 + j]
			if amount > 0.0:
				spot += poses[_joints[k * 4 + j]] * _points[k] * amount
		now[k] = spot
	spots.clear()
	return _through(now, _body_edges, _cloth) + _through(now, _cloth_edges, _body)


# Ogni faccia guarda solo gli spigoli che le stanno vicino, presi da una griglia: gli stessi di una prova di tutti
# contro tutti, molto prima.
func _through(now: PackedVector3Array, edges: PackedInt32Array, faces: PackedInt32Array) -> int:
	var found: int = 0
	var boxes: Array[AABB] = []
	var zone: AABB = AABB(now[faces[0]], Vector3.ZERO)
	for t: int in range(0, faces.size(), 3):
		var box: AABB = AABB(now[faces[t]], Vector3.ZERO).expand(now[faces[t + 1]]).expand(now[faces[t + 2]])
		boxes.append(box)
		zone = zone.merge(box)
	zone = zone.grow(CELL * 0.01)
	var size: Vector3i = Vector3i(zone.size / CELL) + Vector3i.ONE
	var grid: Dictionary[int, PackedInt32Array] = {}
	for e: int in range(0, edges.size(), 2):
		var p: Vector3 = now[edges[e]]
		var q: Vector3 = now[edges[e + 1]]
		var box: AABB = AABB(p, Vector3.ZERO).expand(q)
		if not zone.intersects(box.grow(CELL * 0.01)):
			continue
		var low: Vector3i = _cell(box.position, zone, size)
		var high: Vector3i = _cell(box.end, zone, size)
		for x: int in range(low.x, high.x + 1):
			for y: int in range(low.y, high.y + 1):
				for z: int in range(low.z, high.z + 1):
					var cell: int = (z * size.y + y) * size.x + x
					if not grid.has(cell):
						grid[cell] = PackedInt32Array()
					grid[cell].append(e)
	var seen: PackedInt32Array = PackedInt32Array()
	seen.resize(edges.size())
	seen.fill(-1)
	for k: int in boxes.size():
		var box: AABB = boxes[k]
		var low: Vector3i = _cell(box.position, zone, size)
		var high: Vector3i = _cell(box.end, zone, size)
		var near: PackedInt32Array = PackedInt32Array()
		for x: int in range(low.x, high.x + 1):
			for y: int in range(low.y, high.y + 1):
				for z: int in range(low.z, high.z + 1):
					for e: int in grid.get((z * size.y + y) * size.x + x, NOTHING):
						if seen[e] != k:
							seen[e] = k
							near.append(e)
		if near.is_empty():
			continue
		near.sort()
		var a: Vector3 = now[faces[k * 3]]
		var b: Vector3 = now[faces[k * 3 + 1]]
		var c: Vector3 = now[faces[k * 3 + 2]]
		for e: int in near:
			var p: Vector3 = now[edges[e]]
			var q: Vector3 = now[edges[e + 1]]
			if box.intersects_segment(p, q) == null:
				continue
			var where: Variant = Geometry3D.segment_intersects_triangle(p, q, a, b, c)
			if where != null and not _in_fold(where):
				found += 1
				spots.append("%s in %s alto %.2f avanti %.2f lato %.2f" % [_main(edges[e]), _main(faces[k * 3]), where.y, where.z, where.x])
	return found


func _cell(spot: Vector3, zone: AABB, size: Vector3i) -> Vector3i:
	return Vector3i(((spot - zone.position) / CELL).floor()).clamp(Vector3i.ZERO, size - Vector3i.ONE)


func _in_fold(spot: Vector3) -> bool:
	if fold <= 0.0:
		return false
	for hip: String in ["thighL", "thighR"]:
		if _skeleton.get_bone_global_pose(_skeleton.find_bone(hip)).origin.distance_to(spot) < fold:
			return true
	return false


func _flat(edges: Dictionary[Vector2i, bool]) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for edge: Vector2i in edges:
		out.append(edge.x)
		out.append(edge.y)
	return out


func _main(k: int) -> String:
	var best: int = 0
	for j: int in 4:
		if _amounts[k * 4 + j] > _amounts[k * 4 + best]:
			best = j
	return _skeleton.get_bone_name(_bones[_joints[k * 4 + best]])


func _share(k: int, names: Array[String]) -> float:
	var sum: float = 0.0
	for j: int in 4:
		if _skeleton.get_bone_name(_bones[_joints[k * 4 + j]]) in names:
			sum += _amounts[k * 4 + j]
	return sum
