class_name MapChecksRocks
extends RefCounted
## I controlli delle rocce per la vetrina della mappa (map_view_test.gd, che li
## conta e li stampa). Guardano i dati e le forme vere, vertice per vertice:
## funzionano anche senza schermo.

const MIN_ROCKS: int = 20
## Tutte le rocce insieme, in triangoli.
const MAX_TRIANGLES: int = 60000
## Lungo un ostacolo di roccia si guarda ogni tanto così (unità).
const COVER_STEP: float = 1.5
## Il contorno della base si guarda ogni tanto così (unità).
const FOOT_STEP: float = 0.25
## I vertici entro questa distanza dal più basso sono la base della forma.
const BASE_TOLERANCE: float = 0.01
## Quanti posti sbagliati si scrivono, al massimo.
const MAX_LISTED: int = 6


## L'esito di un controllo.
class Result extends RefCounted:
	var what: String
	var ok: bool
	var detail: String

	func _init(new_what: String, new_ok: bool, new_detail: String) -> void:
		what = new_what
		ok = new_ok
		detail = new_detail


static func run(map: MapData) -> Array[Result]:
	var results: Array[Result] = [_check_list(map)]
	# Se l'elenco è rotto le forme non si possono guardare: gli altri non passano.
	if results[0].ok:
		var tops: PackedFloat32Array = _tops(map)
		results.append_array([_check_inside(map, tops), _check_low(map, tops), _check_seated(map),
				_check_covered(map, tops)])
	else:
		for what: String in ["dentro le forme", "basse nel campo", "appoggiate", "ostacoli coperti"]:
			results.append(Result.new(what, false, "senza rocce non c'è niente da guardare"))
	return results


static func _check_list(map: MapData) -> Result:
	var whole: bool = map.rocks.size() % MapData.ROCK_STRIDE == 0
	var triangles: int = 0
	var wrong: int = 0
	if whole:
		for i: int in map.rock_count():
			var shape: int = map.rock_shape(i)
			if shape < 0 or shape >= map.rock_meshes.size() or map.rock_meshes[shape] == null:
				wrong += 1
			else:
				triangles += map.rock_meshes[shape].get_faces().size() / 3
	return Result.new("rocce", whole and map.rock_count() >= MIN_ROCKS and wrong == 0
			and triangles <= MAX_TRIANGLES,
			"%d rocce (almeno %d) di %d forme, %d numeri, %d senza forma, %d triangoli in tutto (al massimo %d)" % [
			map.rock_count(), MIN_ROCKS, map.rock_meshes.size(), map.rocks.size(), wrong, triangles,
			MAX_TRIANGLES])


## Chi è alto abbastanza da coprire una creatura sta dove non si cammina.
static func _check_inside(map: MapData, tops: PackedFloat32Array) -> Result:
	var tall: int = 0
	var wrong: PackedStringArray = PackedStringArray()
	for i: int in map.rock_count():
		if tops[i] <= map.max_decor_height:
			continue
		tall += 1
		var spot: Vector2 = _spot(map, i)
		var inside: bool = false
		for obstacle: MapObstacle in map.obstacles:
			if obstacle.kind != MapObstacle.Kind.WATER:
				inside = inside or _distance(spot, obstacle) <= obstacle.radius
		if not inside:
			wrong.append(_place(spot))
	return Result.new("dentro le forme", tall > 0 and wrong.is_empty(),
			"%d rocce più alte di %.1f, %d col centro fuori da roccia e bordo%s" % [tall,
			map.max_decor_height, wrong.size(), _list(wrong)])


static func _check_low(map: MapData, tops: PackedFloat32Array) -> Result:
	var border: PackedVector2Array = PackedVector2Array()
	for obstacle: MapObstacle in map.obstacles:
		if obstacle.kind == MapObstacle.Kind.BORDER:
			border = obstacle.points
	var inside: int = 0
	var highest: float = 0.0
	var wrong: PackedStringArray = PackedStringArray()
	for i: int in map.rock_count():
		var spot: Vector2 = _spot(map, i)
		if not Geometry2D.is_point_in_polygon(spot, border):
			continue
		inside += 1
		highest = maxf(highest, tops[i])
		if tops[i] > map.max_field_obstacle_height:
			wrong.append("%s alta %.2f" % [_place(spot), tops[i]])
	return Result.new("basse nel campo", inside > 0 and wrong.is_empty(),
			"%d rocce dentro il contorno del campo, la più alta %.2f sopra il terreno (al massimo %.1f)%s" % [
			inside, highest, map.max_field_obstacle_height, _list(wrong)])


## La base di ogni roccia è interrata tutt'attorno: niente fessure da cui si
## vede sotto. Si segue il contorno vero della base, lato per lato.
static func _check_seated(map: MapData) -> Result:
	var outlines: Array[PackedVector3Array] = []
	for mesh: Mesh in map.rock_meshes:
		outlines.append(_base_outline(mesh))
	var points: int = 0
	var shallowest: float = INF
	var wrong: PackedStringArray = PackedStringArray()
	for i: int in map.rock_count():
		var place: Transform3D = map.rock_transform(i)
		var outline: PackedVector3Array = outlines[map.rock_shape(i)]
		var least: float = -INF if outline.size() < 3 else INF
		for corner: int in outline.size():
			var from: Vector3 = place * outline[corner]
			var to: Vector3 = place * outline[(corner + 1) % outline.size()]
			var pieces: int = maxi(1, ceili(from.distance_to(to) / FOOT_STEP))
			for piece: int in pieces:
				var foot: Vector3 = from.lerp(to, float(piece) / pieces)
				least = minf(least, map.height_at(Vector2(foot.x, foot.z)) - foot.y)
				points += 1
		shallowest = minf(shallowest, least)
		if least <= 0.0:
			wrong.append("%s scoperta di %.2f" % [_place(_spot(map, i)), -least])
	return Result.new("appoggiate", points > 0 and wrong.is_empty(),
			"%d punti sul contorno delle basi, il meno interrato %.2f sotto il terreno%s" % [points,
			shallowest, _list(wrong)])


## Niente muri invisibili: dove un ostacolo di roccia ferma chi cammina c'è una
## roccia che si vede (non un sassolino da decorazione).
static func _check_covered(map: MapData, tops: PackedFloat32Array) -> Result:
	var points: int = 0
	var worst: float = 0.0
	var wrong: PackedStringArray = PackedStringArray()
	for obstacle: MapObstacle in map.obstacles:
		if obstacle.kind != MapObstacle.Kind.ROCK:
			continue
		for point: Vector2 in _along(obstacle.points, COVER_STEP):
			var nearest: float = INF
			for i: int in map.rock_count():
				if tops[i] > map.max_decor_height:
					nearest = minf(nearest, point.distance_to(_spot(map, i)))
			points += 1
			worst = maxf(worst, nearest)
			if nearest > obstacle.radius:
				wrong.append(_place(point))
	return Result.new("ostacoli coperti", points > 0 and wrong.is_empty(),
			"%d punti lungo parete e massi, la roccia più vicina al massimo a %.2f, %d scoperti%s" % [
			points, worst, wrong.size(), _list(wrong)])


# ---------------------------------------------------------------------------


static func _spot(map: MapData, index: int) -> Vector2:
	var origin: Vector3 = map.rock_transform(index).origin
	return Vector2(origin.x, origin.z)


## Di quanto la cima di ogni roccia sta sopra il terreno che ha sotto.
static func _tops(map: MapData) -> PackedFloat32Array:
	var tops := PackedFloat32Array()
	for i: int in map.rock_count():
		var place: Transform3D = map.rock_transform(i)
		var top: float = -INF
		for vertex: Vector3 in map.rock_meshes[map.rock_shape(i)].get_faces():
			var point: Vector3 = place * vertex
			top = maxf(top, point.y - map.height_at(Vector2(point.x, point.z)))
		tops.append(top)
	return tops


## Il contorno della base di una forma: i suoi vertici più bassi, in giro.
static func _base_outline(mesh: Mesh) -> PackedVector3Array:
	var base: float = mesh.get_aabb().position.y
	var low := PackedVector2Array()
	for vertex: Vector3 in mesh.get_faces():
		if vertex.y <= base + BASE_TOLERANCE:
			low.append(Vector2(vertex.x, vertex.z))
	var outline := PackedVector3Array()
	for point: Vector2 in Geometry2D.convex_hull(low):
		outline.append(Vector3(point.x, base, point.y))
	return outline


## Un punto ogni `step` lungo la spezzata, estremi compresi.
static func _along(points: PackedVector2Array, step: float) -> PackedVector2Array:
	var found := PackedVector2Array([points[0]])
	var left: float = step
	for i: int in points.size() - 1:
		var length: float = points[i].distance_to(points[i + 1])
		while left <= length:
			found.append(points[i].lerp(points[i + 1], left / length))
			left += step
		left -= length
	found.append(points[points.size() - 1])
	return found


static func _distance(spot: Vector2, obstacle: MapObstacle) -> float:
	var nearest: float = INF
	var count: int = obstacle.points.size()
	for i: int in count if obstacle.closed else count - 1:
		nearest = minf(nearest, spot.distance_to(Geometry2D.get_closest_point_to_segment(spot,
				obstacle.points[i], obstacle.points[(i + 1) % count])))
	return nearest


static func _place(spot: Vector2) -> String:
	return "(%.1f, %.1f)" % [spot.x, spot.y]


static func _list(wrong: PackedStringArray) -> String:
	if wrong.is_empty():
		return ""
	return ": " + ", ".join(wrong.slice(0, MAX_LISTED)) + (", ..." if wrong.size() > MAX_LISTED else "")
