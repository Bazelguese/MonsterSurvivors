class_name SightLine
extends RefCounted
## Quanto è coperto uno sguardo, da un occhio a un punto: colline, rocce della mappa e costruzioni. Serve a
## chi dirige una scena per girarla dalla parte libera (ZonesEntrance, EvolutionScene).

## In quanti punti si guarda, quanto sopra il terreno deve passare lo sguardo, quanto pesa una costruzione.
const LOOKS: int = 7
const CLEAR: float = 0.5
const SOLID_WEIGHT: float = 4.0
## Quanto è più largo di un tronco quello che copre, e da che altezza una cosa la sa già la quota delle rocce.
const TRUNK_ROOM: float = 0.4
const TOLD: float = 1.0
const CUBE: AABB = AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE)
## Una roccia è più tonda del cubo che la contiene.
const BOX_SHARE: float = 0.88
const FLAT: float = 0.2


## 0 = non lo copre niente. map_shape vuoto = si guarda solo il terreno; solids = le costruzioni, tonde (x, z,
## raggio).
static func hidden(eye: Vector3, look: Vector3, terrain: TerrainData, map_shape: MapShape, solids: PackedVector3Array) -> float:
	var sum: float = 0.0
	for k: int in LOOKS:
		var at: Vector3 = eye.lerp(look, float(k) / LOOKS)
		var flat: Vector2 = Vector2(at.x, at.z)
		var high: float = TerrainData.height(terrain, flat)
		if map_shape != null and map_shape.has_eye_floor():
			high = maxf(high, map_shape.roof_at(flat))
		sum += maxf(high + CLEAR - at.y, 0.0)
		for solid: Vector3 in solids:
			if flat.distance_squared_to(Vector2(solid.x, solid.y)) < solid.z * solid.z:
				sum += SOLID_WEIGHT / LOOKS
				break
	return sum


## Quanta parte di questi punti non si vede dall'occhio per colpa delle cose in boxes (0-1): ognuna è il contrario
## della sua posa, da near_boxes. Il primo punto conta il doppio.
static func boxed(eye: Vector3, points: PackedVector3Array, boxes: Array[Transform3D]) -> float:
	var sum: float = 0.0
	for k: int in points.size():
		for box: Transform3D in boxes:
			if CUBE.intersects_segment(box * eye, box * points[k]) != null:
				sum += 2.0 if k == 0 else 1.0
				break
	return sum / (points.size() + 1.0)


## Per ogni copia di una forma, il cubo che la contiene.
static func boxes_of(shape: Mesh, poses: Array) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var room: AABB = shape.get_aabb()
	var fit: Transform3D = Transform3D(Basis.from_scale(room.size.maxf(0.05) * BOX_SHARE), room.get_center())
	for pose: Transform3D in poses:
		out.append(pose * fit)
	return out


## Come boxes_of, per i pezzi già in scena sotto questi nodi. Le colonne di luce e le ombre a terra non coprono.
static func boxes_under(roots: Array[Node]) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for root: Node in roots:
		var piece: MeshInstance3D = root as MeshInstance3D
		if piece != null and piece.mesh != null and not piece.is_queued_for_deletion() and not piece.mesh is CylinderMesh and not piece.mesh is QuadMesh and piece.get_aabb().size.y > FLAT:
			out.append_array(boxes_of(piece.mesh, [piece.global_transform]))
		if not root.is_queued_for_deletion():
			out.append_array(boxes_under(root.get_children()))
	return out


## Un pezzo di corpo lungo da from a to e largo wide, come cubo.
static func limb(from: Vector3, to: Vector3, wide: float) -> Transform3D:
	var along: Vector3 = to - from
	var up: Vector3 = along.normalized() if along.length() > 0.01 else Vector3.UP
	var side: Vector3 = up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.BACK).normalized()
	return Transform3D(Basis(side * wide, along + up * wide, side.cross(up) * wide), (from + to) * 0.5)


## Quelle abbastanza vicine da stare in mezzo a uno sguardo lungo reach, già rovesciate.
static func near_boxes(at: Vector3, reach: float, boxes: Array[Transform3D]) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for box: Transform3D in boxes:
		var room: float = reach + (box.basis.x.length() + box.basis.y.length() + box.basis.z.length()) * 0.5
		if box.origin.distance_squared_to(at) < room * room:
			out.append(box.affine_inverse())
	return out


## Quello che può stare in mezzo a uno sguardo lungo reach attorno ad at: le costruzioni, e i tronchi della
## mappa, che la quota delle rocce non sa.
static func around(at: Vector2, reach: float, solids: PackedVector3Array, terrain: TerrainData, map_shape: MapShape) -> PackedVector3Array:
	var near: PackedVector3Array = PackedVector3Array()
	for solid: Vector3 in solids:
		if at.distance_to(Vector2(solid.x, solid.y)) < reach + solid.z:
			near.append(solid)
	if map_shape == null:
		return near
	for obstacle: MapObstacle in map_shape.obstacles:
		if obstacle.points.size() != 1 or at.distance_to(obstacle.points[0]) >= reach + obstacle.radius:
			continue
		var place: Vector2 = obstacle.points[0]
		if not map_shape.has_eye_floor() or map_shape.roof_at(place) < TerrainData.height(terrain, place) + TOLD:
			near.append(Vector3(place.x, place.y, obstacle.radius + TRUNK_ROOM))
	return near
