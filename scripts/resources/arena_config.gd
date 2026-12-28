class_name ArenaConfig
extends Resource
## Dati dell'arena. I valori veri sono in data/config/arena.tres.

## Lato dell'arena quadrata, in unità.
@export var size: float = 0.0
## Distanza minima del domatore dal bordo.
@export var edge_margin: float = 0.0
## Il bordo vero, se il campo non è un quadrato attorno allo zero (vuoto = il quadrato).
@export var shape: MapShape

## In quanti passi, al massimo, ci si scosta dal bordo (clamped).
const PUSHES: int = 6


## Vero se il punto sta nel campo, ad almeno margin dal bordo; con la forma, anche fuori dagli ostacoli.
func holds(p: Vector2, margin: float) -> bool:
	if shape == null:
		return maxf(absf(p.x), absf(p.y)) <= size * 0.5 - margin
	return shape.is_free(p, false) and MapShape.nearest_on(p, shape.stop_line()).distance_to(p) >= margin


## Il punto, spostato dentro quanto serve per stare ad almeno margin dal bordo.
func clamped(p: Vector2, margin: float) -> Vector2:
	if shape == null:
		var most: float = maxf(size * 0.5 - margin, 0.0)
		return p.clamp(Vector2.ONE * -most, Vector2.ONE * most)
	var at: Vector2 = shape.nearest_inside(p)
	for n: int in PUSHES:
		var edge: Vector2 = MapShape.nearest_on(at, shape.stop_line())
		var room: float = at.distance_to(edge)
		if room >= margin:
			break
		var way: Vector2 = edge.direction_to(at) if room > 0.01 else at.direction_to(shape.field.get_center())
		at = shape.nearest_inside(edge + way * (margin + 0.5))
	return at
