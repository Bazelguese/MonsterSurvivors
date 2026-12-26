class_name ClothClip
extends RefCounted
## Per le prove: quante volte le gambe del domatore in 3D attraversano il cappotto. Rifà il corpo
## com'è adesso (ossa e pesi del modello) e conta gli spigoli delle gambe che bucano la stoffa.

var _skeleton: Skeleton3D
var _points: PackedVector3Array
var _joints: PackedInt32Array
var _amounts: PackedFloat32Array
var _binds: Array[Transform3D] = []
var _bones: PackedInt32Array
var _leg_edges: PackedInt32Array
var _coat: PackedInt32Array
var _used: PackedInt32Array


func setup(skeleton: Skeleton3D, mesh: MeshInstance3D) -> void:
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
	var edges: Dictionary[Vector2i, bool] = {}
	for t: int in range(0, index.size(), 3):
		var cloth: float = 0.0
		var leg: float = 0.0
		for j: int in 3:
			cloth += _share(index[t + j], TamerCloth.coat())
			leg += _share(index[t + j], TamerCloth.LEGS)
		if cloth < 1.0 and leg < 2.9:
			continue
		for j: int in 3:
			var a: int = index[t + j]
			var b: int = index[t + (j + 1) % 3]
			used[a] = true
			if cloth >= 1.0:
				_coat.append(a)
			else:
				edges[Vector2i(mini(a, b), maxi(a, b))] = true
	for edge: Vector2i in edges:
		_leg_edges.append(edge.x)
		_leg_edges.append(edge.y)
	_used = PackedInt32Array(used.keys())


## Dove (rispetto al bacino, da fermo in piedi) e quale osso della gamba: l'ultimo conto.
var spots: Array[String] = []


## Quanti spigoli di gamba bucano la stoffa adesso.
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
	var found: int = 0
	spots.clear()
	for t: int in range(0, _coat.size(), 3):
		var a: Vector3 = now[_coat[t]]
		var b: Vector3 = now[_coat[t + 1]]
		var c: Vector3 = now[_coat[t + 2]]
		var box: AABB = AABB(a, Vector3.ZERO).expand(b).expand(c)
		for e: int in range(0, _leg_edges.size(), 2):
			var p: Vector3 = now[_leg_edges[e]]
			var q: Vector3 = now[_leg_edges[e + 1]]
			if box.intersects_segment(p, q) != null and Geometry3D.segment_intersects_triangle(p, q, a, b, c) != null:
				found += 1
				var where: Vector3 = Geometry3D.segment_intersects_triangle(p, q, a, b, c)
				spots.append("%s %s alto %.2f avanti %.2f lato %.2f" % [_main(_leg_edges[e]), _main(_coat[t]), where.y, where.z, where.x])
	return found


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
