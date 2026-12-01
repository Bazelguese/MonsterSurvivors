class_name GroundShapes
extends RefCounted
## Disegno di forme piatte sul pavimento dentro un ImmediateMesh: lo usano la
## mira e gli effetti delle tecniche, così cerchi e strisce sono uguali ovunque.
## I punti sono piatti (x = X del mondo, y = Z del mondo).

const HEIGHT: float = 0.05
const CIRCLE_STEPS: int = 48


## Cerchio pieno con contorno.
static func circle(mesh: ImmediateMesh, center: Vector2, radius: float, color: Color, fill_alpha: float, outline_alpha: float) -> void:
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.surface_set_color(Color(color, clampf(fill_alpha, 0.0, 1.0)))
	for k: int in CIRCLE_STEPS:
		mesh.surface_add_vertex(lift(center))
		mesh.surface_add_vertex(lift(center + Vector2.from_angle(TAU * k / CIRCLE_STEPS) * radius))
		mesh.surface_add_vertex(lift(center + Vector2.from_angle(TAU * (k + 1) / CIRCLE_STEPS) * radius))
	mesh.surface_end()
	ring(mesh, center, radius, Color(color, clampf(outline_alpha, 0.0, 1.0)))


## Solo il contorno di un cerchio.
static func ring(mesh: ImmediateMesh, center: Vector2, radius: float, color: Color) -> void:
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	mesh.surface_set_color(color)
	for k: int in CIRCLE_STEPS:
		mesh.surface_add_vertex(lift(center + Vector2.from_angle(TAU * k / CIRCLE_STEPS) * radius))
		mesh.surface_add_vertex(lift(center + Vector2.from_angle(TAU * (k + 1) / CIRCLE_STEPS) * radius))
	mesh.surface_end()


## Cerchio tratteggiato, fatto di "dashes" trattini.
static func dashed_ring(mesh: ImmediateMesh, center: Vector2, radius: float, color: Color, dashes: int) -> void:
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	mesh.surface_set_color(color)
	var step: float = TAU / (dashes * 2)
	for k: int in dashes:
		mesh.surface_add_vertex(lift(center + Vector2.from_angle(step * (k * 2)) * radius))
		mesh.surface_add_vertex(lift(center + Vector2.from_angle(step * (k * 2 + 1)) * radius))
	mesh.surface_end()


## Striscia piena con contorno, da "from" a "to", larga "width".
static func strip(mesh: ImmediateMesh, from: Vector2, to: Vector2, width: float, color: Color, fill_alpha: float, outline_alpha: float) -> void:
	var side: Vector2 = (to - from).normalized().orthogonal() * width * 0.5
	var corners: PackedVector2Array = PackedVector2Array([from + side, to + side, to - side, from - side])
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.surface_set_color(Color(color, clampf(fill_alpha, 0.0, 1.0)))
	for index: int in [0, 1, 2, 0, 2, 3]:
		mesh.surface_add_vertex(lift(corners[index]))
	mesh.surface_end()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	mesh.surface_set_color(Color(color, clampf(outline_alpha, 0.0, 1.0)))
	for k: int in 4:
		mesh.surface_add_vertex(lift(corners[k]))
		mesh.surface_add_vertex(lift(corners[(k + 1) % 4]))
	mesh.surface_end()


## Settore di cerchio pieno con contorno: un cono visto dall'alto, che parte
## da "origin" verso "direction" (lunga 1), lungo "reach" e aperto "angle_degrees".
static func sector(mesh: ImmediateMesh, origin: Vector2, direction: Vector2, reach: float, angle_degrees: float, color: Color, fill_alpha: float, outline_alpha: float) -> void:
	var steps: int = maxi(int(angle_degrees / 8.0), 3)
	var start: float = direction.angle() - deg_to_rad(angle_degrees) * 0.5
	var step: float = deg_to_rad(angle_degrees) / steps
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.surface_set_color(Color(color, clampf(fill_alpha, 0.0, 1.0)))
	for k: int in steps:
		mesh.surface_add_vertex(lift(origin))
		mesh.surface_add_vertex(lift(origin + Vector2.from_angle(start + step * k) * reach))
		mesh.surface_add_vertex(lift(origin + Vector2.from_angle(start + step * (k + 1)) * reach))
	mesh.surface_end()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	mesh.surface_set_color(Color(color, clampf(outline_alpha, 0.0, 1.0)))
	mesh.surface_add_vertex(lift(origin))
	mesh.surface_add_vertex(lift(origin + Vector2.from_angle(start) * reach))
	for k: int in steps:
		mesh.surface_add_vertex(lift(origin + Vector2.from_angle(start + step * k) * reach))
		mesh.surface_add_vertex(lift(origin + Vector2.from_angle(start + step * (k + 1)) * reach))
	mesh.surface_add_vertex(lift(origin + Vector2.from_angle(start + step * steps) * reach))
	mesh.surface_add_vertex(lift(origin))
	mesh.surface_end()


## Da punto piatto (x, z) a punto 3D appena sopra il pavimento.
static func lift(p: Vector2) -> Vector3:
	return Vector3(p.x, HEIGHT, p.y)
