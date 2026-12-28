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
