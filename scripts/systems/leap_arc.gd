class_name LeapArc
extends RefCounted
## L'arco di un balzo che può avere una roccia sulla strada: conti puri, uguali per i mostri
## della squadra e per gli élite. Senza niente da scavalcare è mezza onda; se c'è una roccia
## l'arco sale subito sopra la sua cima e ci resta fin quasi all'arrivo.


## Cosa c'è da scavalcare fra due punti: si guarda una volta sola, alla partenza. Vuoto se non
## c'è niente (o non c'è la mappa, o non dice quanto sono alte le rocce); se no la quota da
## tenere, clearance sopra la pietra più alta, e in che parte della strada ci si sale (rise
## unità di strada, al più metà).
static func plan(shape: MapShape, from: Vector2, to: Vector2, clearance: float, rise: float) -> PackedFloat32Array:
	var tallest: float = _tallest_between(shape, from, to)
	if tallest <= 0.0:
		return PackedFloat32Array()
	return PackedFloat32Array([tallest + clearance, minf(rise / from.distance_to(to), 0.5)])


## Quanto si è alti dopo un tratto run della strada, lunga total, in un balzo alto height.
static func lift(plan: PackedFloat32Array, run: float, total: float, height: float) -> float:
	if plan.is_empty():
		return sin(PI * run / total) * height
	# Le due quote alla stessa precisione, quella di un elenco di numeri a 32 bit.
	var tops := Vector2(plan[0], height)
	var share: float = run / total
	return smoothstep(0.0, plan[1], minf(share, 1.0 - share)) * maxf(tops.x, tops.y)


# Quanto sporge dal terreno, al massimo, la pietra fra due punti (diversi), sulla strada
# che si vede. Acqua, terreno aperto e mappe senza tetto: niente.
static func _tallest_between(shape: MapShape, from: Vector2, to: Vector2) -> float:
	# Una mappa fatta a mano può non dire quanto sono alte le rocce.
	if shape == null or shape.cell <= 0.0 or shape.height_image == null or shape.roof_image == null or from == to:
		return 0.0
	var tallest: float = 0.0
	for k: int in ceili(from.distance_to(to) / shape.cell) + 1:
		var p: Vector2 = shape.nearest_inside(from.move_toward(to, k * shape.cell))
		tallest = maxf(tallest, shape.roof_at(p) - shape.height_at(p))
	return tallest
