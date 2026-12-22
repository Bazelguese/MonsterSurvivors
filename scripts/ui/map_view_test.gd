extends Node3D
## La vetrina della mappa (docs/PIANO_MAPPE.md, passo M0):
## scenes/tests/test_map_view.tscn. Per ora ci sono solo i controlli sui dati.
## Opzioni (dopo "--"):
##   --check         i controlli automatici. Nel pannello Output un "[ok]" o
##                   "[NO]" per controllo, poi la riga
##                   "Vetrina della mappa: tutto come previsto (N controlli)."
##                   oppure l'elenco di cosa non va.
##   --quit-at-end   si chiude da sola alla fine (codice 1 se qualcosa non va)

## Di quanto può sbagliare una sonda, in unità (l'altezza è scritta a 16 bit).
const PROBE_TOLERANCE: float = 0.02
## Quante sonde scrive il forno.
const PROBE_COUNT: int = 64

@export var map: MapData

var _check_mode: bool = false
var _quit_at_end: bool = false
var _checks: int = 0
var _failures: PackedStringArray = PackedStringArray()


func _ready() -> void:
	_read_args()
	if _check_mode:
		_run_checks()
		_finish()
		return
	print("La vetrina da guardare arriva nei prossimi passi: per ora c'è solo --check.")
	if _quit_at_end:
		get_tree().quit(0)


func _read_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--check":
			_check_mode = true
		elif arg == "--quit-at-end":
			_quit_at_end = true


func _run_checks() -> void:
	if map == null:
		_check("dati", false, "la scena non ha la mappa (data/maps/canyon.tres)")
		return
	_check_data()
	_check_obstacles()
	_check_heights()
	_check_probes()
	_check_outside()
	_check_not_finite()
	_check_start()


func _check_data() -> void:
	var field_ok: bool = (map.field.size.x >= 130.0 and map.field.size.x <= 150.0
			and map.field.size.y >= 130.0 and map.field.size.y <= 150.0)
	_check("dati", map.label == "canyon" and map.rect == Rect2(-150, -150, 300, 260)
			and map.cell == 0.5 and field_ok and map.fords.size() == 2 and map.ford_width > 0.0,
			"label %s, rect %s, cell %s, campo %s, %d guadi larghi %s" % [map.label,
			map.rect, map.cell, map.field.size, map.fords.size(), map.ford_width])


func _check_obstacles() -> void:
	var water: int = 0
	var border: int = 0
	var rocks: int = 0
	var shots_ok: bool = true
	for obstacle: MapObstacle in map.obstacles:
		match obstacle.kind:
			MapObstacle.Kind.WATER:
				water += 1
				shots_ok = shots_ok and not obstacle.stops_shots
			MapObstacle.Kind.BORDER:
				border += 1 if obstacle.closed else 0
				shots_ok = shots_ok and obstacle.stops_shots
			MapObstacle.Kind.ROCK:
				rocks += 1
				shots_ok = shots_ok and obstacle.stops_shots
	_check("ostacoli", water == 1 and border == 1 and rocks >= 5 and shots_ok,
			"%d acqua, %d bordo chiuso, %d rocce, proiettili %s" % [water, border, rocks,
			"giusti" if shots_ok else "SBAGLIATI"])


func _check_heights() -> void:
	var size: Vector2i = map.grid_size()
	var count: int = map.heights().size()
	_check("altezze", count > 0 and count == size.x * size.y,
			"%d altezze per una griglia %d x %d" % [count, size.x, size.y])


func _check_probes() -> void:
	var count: int = map.probe_points.size()
	var worst: float = 0.0
	if count == map.probe_heights.size():
		for i: int in count:
			var error: float = absf(map.height_at(map.probe_points[i]) - map.probe_heights[i])
			worst = maxf(worst, error)
	_check("sonde", count == PROBE_COUNT and map.probe_heights.size() == count
			and worst <= PROBE_TOLERANCE, "%d punti, errore massimo %.4f" % [count, worst])


func _check_outside() -> void:
	var size: Vector2i = map.grid_size()
	var heights: PackedFloat32Array = map.heights()
	var far: float = 1e6
	# [punto lontano, angolo del terreno, posto dell'angolo nella tabella]
	var corners: Array[Array] = [
		[Vector2(-far, -far), map.rect.position, 0],
		[Vector2(far, -far), Vector2(map.rect.end.x, map.rect.position.y), size.x - 1],
		[Vector2(-far, far), Vector2(map.rect.position.x, map.rect.end.y),
				size.x * (size.y - 1)],
		[Vector2(far, far), map.rect.end, size.x * size.y - 1],
	]
	var ok: bool = heights.size() == size.x * size.y
	if ok:
		for corner: Array in corners:
			var outside: float = map.height_at(corner[0])
			ok = (ok and is_equal_approx(outside, map.height_at(corner[1]))
					and is_equal_approx(outside, heights[corner[2]]))
	_check("fuori mappa", ok, "lontano dalla mappa vale l'angolo più vicino")


func _check_not_finite() -> void:
	var ok: bool = true
	for point: Vector2 in [Vector2(NAN, 0.0), Vector2(0.0, NAN), Vector2(NAN, NAN),
			Vector2(INF, -INF)]:
		ok = ok and is_finite(map.height_at(point))
	_check("non finito", ok, "con NAN e INF l'altezza resta un numero")


func _check_start() -> void:
	var height: float = map.height_at(map.start)
	_check("partenza", is_finite(height) and map.field.has_point(map.start),
			"in %s, alta %.2f" % [map.start, height])


func _check(what: String, ok: bool, detail: String) -> void:
	_checks += 1
	if not ok:
		_failures.append(what)
	print("[ok] " if ok else "[NO] ", what, ": ", detail)


func _finish() -> void:
	if _failures.is_empty():
		print("Vetrina della mappa: tutto come previsto (%d controlli)." % _checks)
	else:
		print("Vetrina della mappa: non va: %s." % ", ".join(_failures))
	if _quit_at_end:
		get_tree().quit(0 if _failures.is_empty() else 1)
