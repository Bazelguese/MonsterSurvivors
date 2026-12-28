class_name WildsLandData
extends Resource
## Che cosa cresce e che cosa sta posato sulla Terra intatta (passo T1). I valori li scrive il forno
## (tools/wilds_bake.py) in data/wilds/land.tres.

## Quanti numeri per ogni albero e per ogni masso.
const TREE: int = 8
const SLIDE: int = 5
## I tipi d'albero, nell'ordine del forno; il cespuglio non ferma nessuno.
const KINDS: PackedStringArray = ["column", "oak", "crooked", "pine", "bush"]
const BUSH: int = 4
## Le cose posate a terra nella notte del Bosco: quanti numeri per ognuna, i tipi, e i cerchi che fermano chi
## cammina (quanto in là lungo la x del modello, raggio). I funghi non fermano nessuno.
const THING: int = 7
const THINGS: PackedStringArray = ["log", "stump", "stones", "shrooms"]
const THING_DISCS: Array[Array] = [
	[Vector2(-2.7, 0.6), Vector2(-1.6, 0.6), Vector2(-0.5, 0.55), Vector2(0.6, 0.55), Vector2(1.6, 0.5), Vector2(2.4, 0.45)],
	[Vector2(0.0, 0.85)],
	[Vector2(0.0, 1.15), Vector2(1.5, 0.7)],
	[],
]

## Per ogni albero: x, quota, z, grandezza, giro (gradi), tipo, numero suo (0-1), regione.
@export var trees: PackedFloat32Array = PackedFloat32Array()
## Per ogni cosa a terra: x, quota, z, grandezza, giro (gradi), tipo, numero suo (0-1).
@export var things: PackedFloat32Array = PackedFloat32Array()
## Le frane che chiudono le strade verso le altre regioni: x, quota, z, grandezza, giro.
@export var slides: PackedFloat32Array = PackedFloat32Array()


func tree_count() -> int:
	return trees.size() / TREE


func thing_count() -> int:
	return things.size() / THING


func slide_count() -> int:
	return slides.size() / SLIDE


## Aggiunge i tronchi agli ostacoli di una forma sfornata, una volta sola; di notte anche le cose a terra.
func plant_in(shape: MapShape, radius: float, with_things: bool = false) -> void:
	if not shape.has_meta(&"trunks"):
		shape.obstacles = shape.obstacles + trunks(shape.field.grow(4.0), radius)
		if with_things:
			shape.obstacles = shape.obstacles + lying()
		shape.set_meta(&"trunks", true)


## I tronchi dentro il riquadro, come ostacoli per chi cammina (raggio = quello del tronco per la grandezza).
func trunks(area: Rect2, radius: float) -> Array[MapObstacle]:
	var found: Array[MapObstacle] = []
	for k: int in tree_count():
		var at: int = k * TREE
		var place: Vector2 = Vector2(trees[at], trees[at + 2])
		if roundi(trees[at + 5]) == BUSH or not area.has_point(place):
			continue
		found.append(_disc(place, radius * trees[at + 3]))
	return found


## Tronchi caduti, ceppi e sassi come ostacoli: cerchi in fila, girati come il modello.
func lying() -> Array[MapObstacle]:
	var found: Array[MapObstacle] = []
	for k: int in thing_count():
		var at: int = k * THING
		var way: Vector2 = Vector2.from_angle(-deg_to_rad(things[at + 4]))
		for disc: Vector2 in THING_DISCS[roundi(things[at + 5])]:
			found.append(_disc(Vector2(things[at], things[at + 2]) + way * disc.x * things[at + 3], disc.y * things[at + 3]))
	return found


static func _disc(place: Vector2, radius: float) -> MapObstacle:
	var disc: MapObstacle = MapObstacle.new()
	disc.kind = MapObstacle.Kind.ROCK
	disc.points = PackedVector2Array([place])
	disc.radius = radius
	return disc
