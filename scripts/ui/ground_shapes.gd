class_name GroundShapes
extends RefCounted
## Disegno di forme piatte sul pavimento dentro un ImmediateMesh: lo usano la
## mira e gli effetti delle tecniche, così cerchi e strisce sono uguali ovunque.
## I punti sono piatti (x = X del mondo, y = Z del mondo). Con un rilievo le
## forme si dividono in quadretti e si posano sul pendio.

const HEIGHT: float = 0.05
const CIRCLE_STEPS: int = 48
## Sulle colline: lato massimo di un quadretto, e quanto in più si sta sopra.
const HILL_STEP: float = 0.8
const HILL_LIFT: float = 0.03
## Sulle colline il fondo dei cerchi ha meno spicchi (il bordo resta tondo).
const HILL_CIRCLE_STEPS: int = 24
## Quanta parte del suo riquadro riempie di solito un foglio steso.
const RAISED_FILL: float = 0.8
## Di quanto può alzarsi al massimo il centro di un foglio alzato, in unità: di
## più coprirebbe le gambe di chi ci sta sopra.
const RAISED_HIGHEST: float = 0.18


## Cerchio pieno con contorno.
static func circle(mesh: ImmediateMesh, center: Vector2, radius: float, color: Color, fill_alpha: float, outline_alpha: float, terrain: TerrainData = null) -> void:
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.surface_set_color(Color(color, clampf(fill_alpha, 0.0, 1.0)))
	if terrain != null:
		_drape(mesh, terrain, _cuts(radius), HILL_CIRCLE_STEPS, func(far: float, around: float) -> Vector2:
			return center + Vector2.from_angle(TAU * around) * radius * far)
	else:
		for k: int in CIRCLE_STEPS:
			mesh.surface_add_vertex(lift(center, terrain))
			mesh.surface_add_vertex(lift(center + Vector2.from_angle(TAU * k / CIRCLE_STEPS) * radius, terrain))
			mesh.surface_add_vertex(lift(center + Vector2.from_angle(TAU * (k + 1) / CIRCLE_STEPS) * radius, terrain))
	mesh.surface_end()
	if terrain != null and outline_alpha <= 0.0:
		return  # sulle colline ogni punto costa: un filo invisibile non si fa
	ring(mesh, center, radius, Color(color, clampf(outline_alpha, 0.0, 1.0)), terrain)


## Solo il contorno di un cerchio.
static func ring(mesh: ImmediateMesh, center: Vector2, radius: float, color: Color, terrain: TerrainData = null) -> void:
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	mesh.surface_set_color(color)
	for k: int in CIRCLE_STEPS:
		mesh.surface_add_vertex(lift(center + Vector2.from_angle(TAU * k / CIRCLE_STEPS) * radius, terrain))
		mesh.surface_add_vertex(lift(center + Vector2.from_angle(TAU * (k + 1) / CIRCLE_STEPS) * radius, terrain))
	mesh.surface_end()


## Cerchio tratteggiato, fatto di "dashes" trattini.
static func dashed_ring(mesh: ImmediateMesh, center: Vector2, radius: float, color: Color, dashes: int, terrain: TerrainData = null) -> void:
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	mesh.surface_set_color(color)
	var step: float = TAU / (dashes * 2)
	for k: int in dashes:
		mesh.surface_add_vertex(lift(center + Vector2.from_angle(step * (k * 2)) * radius, terrain))
		mesh.surface_add_vertex(lift(center + Vector2.from_angle(step * (k * 2 + 1)) * radius, terrain))
	mesh.surface_end()


## Striscia piena con contorno, da "from" a "to", larga "width".
static func strip(mesh: ImmediateMesh, from: Vector2, to: Vector2, width: float, color: Color, fill_alpha: float, outline_alpha: float, terrain: TerrainData = null) -> void:
	var side: Vector2 = (to - from).normalized().orthogonal() * width * 0.5
	var corners: PackedVector2Array = PackedVector2Array([from + side, to + side, to - side, from - side])
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.surface_set_color(Color(color, clampf(fill_alpha, 0.0, 1.0)))
	if terrain != null:
		_drape(mesh, terrain, _cuts(from.distance_to(to)), _cuts(width), func(far: float, across: float) -> Vector2:
			return from.lerp(to, far) + side * (1.0 - 2.0 * across))
	else:
		for index: int in [0, 1, 2, 0, 2, 3]:
			mesh.surface_add_vertex(lift(corners[index], terrain))
	mesh.surface_end()
	if terrain != null and outline_alpha <= 0.0:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	mesh.surface_set_color(Color(color, clampf(outline_alpha, 0.0, 1.0)))
	for k: int in 4:
		mesh.surface_add_vertex(lift(corners[k], terrain))
		mesh.surface_add_vertex(lift(corners[(k + 1) % 4], terrain))
	mesh.surface_end()


## Settore di cerchio pieno con contorno: un cono visto dall'alto, che parte
## da "origin" verso "direction" (lunga 1), lungo "reach" e aperto "angle_degrees".
static func sector(mesh: ImmediateMesh, origin: Vector2, direction: Vector2, reach: float, angle_degrees: float, color: Color, fill_alpha: float, outline_alpha: float, terrain: TerrainData = null) -> void:
	var steps: int = maxi(int(angle_degrees / 8.0), 3)
	var start: float = direction.angle() - deg_to_rad(angle_degrees) * 0.5
	var step: float = deg_to_rad(angle_degrees) / steps
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.surface_set_color(Color(color, clampf(fill_alpha, 0.0, 1.0)))
	if terrain != null:
		_drape(mesh, terrain, _cuts(reach), steps, func(far: float, around: float) -> Vector2:
			return origin + Vector2.from_angle(start + step * steps * around) * reach * far)
	else:
		for k: int in steps:
			mesh.surface_add_vertex(lift(origin, terrain))
			mesh.surface_add_vertex(lift(origin + Vector2.from_angle(start + step * k) * reach, terrain))
			mesh.surface_add_vertex(lift(origin + Vector2.from_angle(start + step * (k + 1)) * reach, terrain))
	mesh.surface_end()
	if terrain != null and outline_alpha <= 0.0:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	mesh.surface_set_color(Color(color, clampf(outline_alpha, 0.0, 1.0)))
	mesh.surface_add_vertex(lift(origin, terrain))
	mesh.surface_add_vertex(lift(origin + Vector2.from_angle(start) * reach, terrain))
	for k: int in steps:
		mesh.surface_add_vertex(lift(origin + Vector2.from_angle(start + step * k) * reach, terrain))
		mesh.surface_add_vertex(lift(origin + Vector2.from_angle(start + step * (k + 1)) * reach, terrain))
	mesh.surface_add_vertex(lift(origin + Vector2.from_angle(start + step * steps) * reach, terrain))
	mesh.surface_add_vertex(lift(origin, terrain))
	mesh.surface_end()


## Da punto piatto (x, z) a punto 3D appena sopra il pavimento.
static func lift(p: Vector2, terrain: TerrainData = null) -> Vector3:
	return TerrainData.ground(terrain, p, HEIGHT if terrain == null else HEIGHT + HILL_LIFT)


# Un pezzo di superficie posato sul pendio: rows x cols quadretti, con il punto
# di ogni nodo dato da "at" (due quote da 0 a 1). Va chiamata a superficie aperta.
static func _drape(mesh: ImmediateMesh, terrain: TerrainData, rows: int, cols: int, at: Callable) -> void:
	var nodes: PackedVector3Array = PackedVector3Array()
	for r: int in rows + 1:
		for c: int in cols + 1:
			nodes.append(lift(at.call(float(r) / rows, float(c) / cols), terrain))
	for r: int in rows:
		for c: int in cols:
			var k: int = r * (cols + 1) + c
			for index: int in [k, k + 1, k + cols + 2, k, k + cols + 2, k + cols + 1]:
				mesh.surface_add_vertex(nodes[index])


# In quanti quadretti dividere una lunghezza.
static func _cuts(length: float) -> int:
	return maxi(ceili(length / HILL_STEP), 1)


## Una linea spessa "width" che passa per i punti (chiusa: torna al primo).
static func band(mesh: ImmediateMesh, points: PackedVector2Array, closed: bool, width: float, color: Color, terrain: TerrainData = null) -> void:
	var count: int = points.size()
	if count < 2:
		return
	var half: float = width * 0.5
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.surface_set_color(color)
	var segments: int = count if closed else count - 1
	for k: int in segments:
		var from: Vector2 = points[k]
		var to: Vector2 = points[(k + 1) % count]
		var along: Vector2 = (to - from).normalized()
		var side: Vector2 = along.orthogonal() * half
		# Allungato di mezzo spessore ai due capi: niente buchi negli angoli.
		from -= along * half
		to += along * half
		if terrain != null:
			_drape(mesh, terrain, _cuts(from.distance_to(to)), 1, func(far: float, across: float) -> Vector2:
				return from.lerp(to, far) + side * (1.0 - 2.0 * across))
			continue
		for p: Vector2 in [from + side, to + side, to - side, from + side, to - side, from - side]:
			mesh.surface_add_vertex(lift(p, terrain))
	mesh.surface_end()


## Gli stessi punti con altri in mezzo, perché il contorno (chiuso) segua il
## pendio anche nei lati lunghi. Senza rilievo restano quelli.
static func denser(points: PackedVector2Array, terrain: TerrainData) -> PackedVector2Array:
	if terrain == null:
		return points
	var out: PackedVector2Array = PackedVector2Array()
	for k: int in points.size():
		var to: Vector2 = points[(k + 1) % points.size()]
		var cuts: int = _cuts(points[k].distance_to(to))
		for n: int in cuts:
			out.append(points[k].lerp(to, float(n) / cuts))
	return out


## Gli assi (lungo, traverso, su) di un foglio steso a terra, alzati di degrees
## dalla parte lontana da chi guarda: con una camera molto bassa, steso del
## tutto, sarebbe una riga. around = l'asse che resta a terra (zero = quello
## orizzontale dello schermo). half = metà della sua larghezza: uno grande si alza
## di meno (0 = non conta).
static func raised(axes: Array[Vector3], view: Basis, degrees: float, around: Vector3 = Vector3.ZERO, half: float = 0.0) -> Array[Vector3]:
	if is_zero_approx(degrees):
		return axes
	var hinge: Vector3 = around if around != Vector3.ZERO else Vector3(view.x.x, 0.0, view.x.z)
	hinge = hinge.normalized()
	var back: Vector3 = Vector3(-view.z.x, 0.0, -view.z.z)
	var angle: float = deg_to_rad(degrees)
	if half > 0.0:
		angle = minf(angle, asin(minf(RAISED_HIGHEST / (half * RAISED_FILL), 1.0)))
	var turned: Basis = Basis(hinge, angle * (1.0 if hinge.cross(back).y >= 0.0 else -1.0))
	var out: Array[Vector3] = []
	for axis: Vector3 in axes:
		out.append(turned * axis)
	return out


## Di quanto va alzato il centro di quel foglio (grande size) perché il bordo
## vicino resti a terra.
static func raised_center(axes: Array[Vector3], size: Vector2) -> float:
	return (absf(axes[0].y) * size.x + absf(axes[1].y) * size.y) * 0.5 * RAISED_FILL


## I punti del bordo di un cerchio.
static func circle_points(center: Vector2, radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in CIRCLE_STEPS:
		points.append(center + Vector2.from_angle(TAU * k / CIRCLE_STEPS) * radius)
	return points


## I punti del bordo di una striscia da "from" a "to", larga "width".
static func strip_points(from: Vector2, to: Vector2, width: float) -> PackedVector2Array:
	var side: Vector2 = (to - from).normalized().orthogonal() * width * 0.5
	return PackedVector2Array([from + side, to + side, to - side, from - side])


## I punti del bordo di un settore (vedi sector).
static func sector_points(origin: Vector2, direction: Vector2, reach: float, angle_degrees: float) -> PackedVector2Array:
	var steps: int = maxi(int(angle_degrees / 8.0), 3)
	var start: float = direction.angle() - deg_to_rad(angle_degrees) * 0.5
	var step: float = deg_to_rad(angle_degrees) / steps
	var points: PackedVector2Array = PackedVector2Array([origin])
	for k: int in steps + 1:
		points.append(origin + Vector2.from_angle(start + step * k) * reach)
	return points
