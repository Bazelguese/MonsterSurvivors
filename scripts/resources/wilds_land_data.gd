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

## Per ogni albero: x, quota, z, grandezza, giro (gradi), tipo, numero suo (0-1), regione.
@export var trees: PackedFloat32Array = PackedFloat32Array()
## Le frane che chiudono le strade verso le altre regioni: x, quota, z, grandezza, giro.
@export var slides: PackedFloat32Array = PackedFloat32Array()


func tree_count() -> int:
	return trees.size() / TREE


func slide_count() -> int:
	return slides.size() / SLIDE


## Aggiunge i tronchi agli ostacoli di una forma sfornata, una volta sola.
func plant_in(shape: MapShape, radius: float) -> void:
	if not shape.has_meta(&"trunks"):
		shape.obstacles = shape.obstacles + trunks(shape.field.grow(4.0), radius)
		shape.set_meta(&"trunks", true)


## I tronchi dentro il riquadro, come ostacoli per chi cammina (raggio = quello del tronco per la grandezza).
func trunks(area: Rect2, radius: float) -> Array[MapObstacle]:
	var found: Array[MapObstacle] = []
	for k: int in tree_count():
		var at: int = k * TREE
		var place: Vector2 = Vector2(trees[at], trees[at + 2])
		if roundi(trees[at + 5]) == BUSH or not area.has_point(place):
			continue
		var trunk: MapObstacle = MapObstacle.new()
		trunk.kind = MapObstacle.Kind.ROCK
		trunk.points = PackedVector2Array([place])
		trunk.radius = radius * trees[at + 3]
		found.append(trunk)
	return found
