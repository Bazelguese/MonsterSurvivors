class_name MapChecksWater
extends RefCounted
## I controlli del torrente per la vetrina della mappa (map_view_test.gd, che li
## conta e li stampa): il tempo dell'acqua, il suo ritorno all'inizio e dove sta
## il nastro. Usano l'esito di MapChecksRocks.

## Gli shader della mappa: nessuno deve leggere il tempo del motore.
const SHADERS: Array[String] = ["res://shaders/map_water.gdshader", "res://shaders/map_terrain.gdshader",
		"res://shaders/map_common.gdshaderinc", "res://shaders/map_prop.gdshader",
		"res://shaders/map_prop_shadow.gdshader", "res://shaders/map_prop.gdshaderinc"]
const ENGINE_CLOCK: String = "TIME"
## Per quanti fotogrammi si guarda scorrere l'acqua, e di quanto può sbagliare.
const FRAMES: int = 60
const TIME_TOLERANCE: float = 0.05
## Il ritorno: quanto prima della fine del periodo si comincia (secondi), entro
## quanti fotogrammi deve tornare, e quanto può cambiare l'immagine (su 255).
const WRAP_LEAD: float = 0.01
const WRAP_FRAMES: int = 30
const MAX_WRAP_DRIFT: float = 2.0
## La controprova: dopo questi secondi l'acqua è altrove, e l'immagine deve
## cambiare almeno tante volte più che al ritorno.
const PROOF_SECONDS: float = 1.0
const PROOF_RATIO: float = 4.0
## Quanta acqua c'è sopra il fondo, al centro: ai guadi e altrove.
const MAX_FORD_DEPTH: float = 0.15
const MIN_DEEP_DEPTH: float = 0.4
## Quanto può distare dal punto che si guarda il pezzo di nastro più vicino.
const NEAREST_VERTEX: float = 0.6


## I controlli che non guardano l'immagine. `focus_speed` è la velocità del gioco nel
## Focus (data/config/time.tres).
static func run(shape: MapShape, terrain: MapTerrain, focus_speed: float) -> Array[MapChecksRocks.Result]:
	var results: Array[MapChecksRocks.Result] = [_check_shaders()]
	results.append(await _check_speed(terrain, "tempo normale", 1.0))
	results.append(await _check_speed(terrain, "Focus", focus_speed))
	results.append(await _check_speed(terrain, "fermo", 0.0))
	terrain.on_sim_speed_changed(1.0)
	results.append(_check_depths(shape, terrain))
	return results


static func _check_shaders() -> MapChecksRocks.Result:
	var wrong := PackedStringArray()
	for path: String in SHADERS:
		var text: String = FileAccess.get_file_as_string(path)
		if text.is_empty():
			wrong.append("%s non si legge" % path.get_file())
		elif text.contains(ENGINE_CLOCK):
			wrong.append("%s lo usa" % path.get_file())
	return MapChecksRocks.Result.new("niente TIME", wrong.is_empty(),
			"%d shader della mappa senza il tempo del motore%s" % [SHADERS.size(),
			"" if wrong.is_empty() else ": " + ", ".join(wrong)])


## In FRAMES fotogrammi l'acqua deve avanzare del loro tempo moltiplicato per `speed`.
static func _check_speed(terrain: MapTerrain, what: String, speed: float) -> MapChecksRocks.Result:
	var tree: SceneTree = terrain.get_tree()
	# Prima un fotogramma a tempo normale: se l'acqua non sa muoversi, che poi stia
	# ferma non prova niente.
	terrain.on_sim_speed_changed(1.0)
	terrain.set_water_time(0.0)
	await tree.process_frame
	await tree.process_frame
	var moves: bool = terrain.water_time() > 0.0
	terrain.on_sim_speed_changed(speed)
	terrain.set_water_time(0.0)
	await tree.process_frame
	# Il segnale arriva prima dei _process del fotogramma: il suo delta si conta qui.
	var from: float = terrain.water_time()
	var elapsed: float = 0.0
	for i: int in FRAMES:
		elapsed += terrain.get_process_delta_time()
		await tree.process_frame
	var grown: float = terrain.water_time() - from
	var wanted: float = elapsed * speed
	var ok: bool = moves and elapsed > 0.0 and absf(grown - wanted) <= wanted * TIME_TOLERANCE
	return MapChecksRocks.Result.new(what, ok,
			"velocità %.2f, %d fotogrammi (%.3f s): l'acqua è andata avanti di %.4f s, attesi %.4f%s" % [
			speed, FRAMES, elapsed, grown, wanted, "" if moves else "; ma non si muove nemmeno a tempo normale"])


## Alla fine del periodo il contatore torna a zero senza che si veda. `grab` dà
## l'immagine di adesso: la camera deve già guardare l'acqua.
static func check_wrap(terrain: MapTerrain, grab: Callable) -> MapChecksRocks.Result:
	var period: float = terrain.water_period()
	if period <= PROOF_SECONDS:
		return MapChecksRocks.Result.new("ritorno", false, "l'acqua non ha un periodo")
	terrain.on_sim_speed_changed(0.0)
	terrain.set_water_time(period - WRAP_LEAD)
	var before: Image = await grab.call()
	# Il giro vero, a tempo di gioco: il contatore deve passare la fine da solo.
	terrain.on_sim_speed_changed(1.0)
	var inside: bool = true
	var wrapped: bool = false
	for i: int in WRAP_FRAMES:
		await terrain.get_tree().process_frame
		var now: float = terrain.water_time()
		inside = inside and now >= 0.0 and now < period
		wrapped = wrapped or now < period * 0.5
	terrain.on_sim_speed_changed(0.0)
	# L'immagine appena dopo, a tempo fermo: i fotogrammi delle prove sono lunghi.
	terrain.set_water_time(period + WRAP_LEAD)
	inside = inside and is_equal_approx(terrain.water_time(), WRAP_LEAD)
	var after: Image = await grab.call()
	terrain.set_water_time(WRAP_LEAD + PROOF_SECONDS)
	var later: Image = await grab.call()
	var drift: float = MapViewMeasure.mean_difference(before, after)
	var change: float = MapViewMeasure.mean_difference(before, later)
	return MapChecksRocks.Result.new("ritorno", inside and wrapped and drift < MAX_WRAP_DRIFT
			and change > drift * PROOF_RATIO and change > 0.0,
			"periodo %.0f s, contatore %s; fra un attimo prima e un attimo dopo l'immagine cambia di %.3f su 255 (meno di %.0f), in %.0f s di %.3f" % [
			period, "sempre dentro e tornato a zero" if inside and wrapped else "FUORI o mai tornato",
			drift, MAX_WRAP_DRIFT, PROOF_SECONDS, change])


## Il nastro sta nel letto: basso ai due guadi, alto altrove, e il suo orlo è sempre
## sotto la riva. Si guardano i vertici veri, e solo il tratto di torrente dentro la linea
## su cui ci si ferma: più a sud l'acqua lascia le rive apposta, e cade dall'orlo. Fra il
## guado e l'acqua alta il letto scende in shape.ford_ramp unità: lì l'acqua è una via
## di mezzo (è già vietata), e deve solo non essere più bassa che al guado.
static func _check_depths(shape: MapShape, terrain: MapTerrain) -> MapChecksRocks.Result:
	var ribbon: PackedVector3Array = terrain.water_vertices()
	var water: MapObstacle = null
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.WATER:
			water = obstacle
	if ribbon.is_empty() or water == null:
		return MapChecksRocks.Result.new("guadi", false, "non c'è acqua da misurare")
	var wrong := PackedStringArray()
	var fords := PackedStringArray()
	for ford: Vector2 in shape.fords:
		var depth: float = _depth_at(shape, ribbon, ford)
		fords.append("%.2f" % depth)
		if not (depth > 0.0 and depth < MAX_FORD_DEPTH):
			wrong.append("guado (%.0f, %.0f) %.2f" % [ford.x, ford.y, depth])
	var walkable: PackedVector2Array = MapChecksRocks.stop_line_of(shape)
	var deep: int = 0
	var outside: int = 0
	var shallowest: float = INF
	for point: Vector2 in water.points:
		if not Geometry2D.is_point_in_polygon(point, walkable):
			outside += 1
			continue
		var from_ford: float = _from_ford(shape, point)
		if from_ford <= 0.0:
			continue
		var depth: float = _depth_at(shape, ribbon, point)
		if from_ford > shape.ford_ramp:
			deep += 1
			shallowest = minf(shallowest, depth)
		if not depth > (MIN_DEEP_DEPTH if from_ford > shape.ford_ramp else 0.0):
			wrong.append("(%.0f, %.0f) %.2f" % [point.x, point.y, depth])
	# L'orlo: chi sta sul filo dell'ostacolo o oltre deve essere sotto terra.
	var edge: int = 0
	var highest: float = -INF
	for vertex: Vector3 in ribbon:
		var spot := Vector2(vertex.x, vertex.z)
		if (MapChecksRocks.distance(spot, water) >= water.radius
				and Geometry2D.is_point_in_polygon(spot, walkable)):
			edge += 1
			highest = maxf(highest, vertex.y - shape.height_at(spot))
	return MapChecksRocks.Result.new("guadi", wrong.is_empty() and shape.fords.size() == 2 and deep > 0
			and edge > 0 and highest < 0.0,
			"acqua ai guadi %s (meno di %.2f), altrove almeno %.2f in %d punti (più di %.1f, oltre la discesa di %.0f unità dal guado; %d punti del torrente stanno oltre dove ci si ferma e non si guardano); %d punti dell'orlo, il più alto a %.2f dalla riva%s" % [
			" e ".join(fords), MAX_FORD_DEPTH, shallowest, deep, MIN_DEEP_DEPTH, shape.ford_ramp, outside, edge, highest,
			"" if wrong.is_empty() else ": sbagliati " + ", ".join(wrong.slice(0, 6))])


## Quanto il nastro sta sopra il fondo vicino a un punto (NAN: lì non c'è).
static func _depth_at(shape: MapShape, ribbon: PackedVector3Array, point: Vector2) -> float:
	var nearest: float = NEAREST_VERTEX
	var depth: float = NAN
	for vertex: Vector3 in ribbon:
		var spot := Vector2(vertex.x, vertex.z)
		var away: float = spot.distance_to(point)
		if away < nearest:
			nearest = away
			depth = vertex.y - shape.height_at(spot)
	return depth


## Quanto un punto è oltre il cerchio del guado più vicino (negativo: è dentro).
static func _from_ford(shape: MapShape, point: Vector2) -> float:
	var nearest: float = INF
	for ford: Vector2 in shape.fords:
		nearest = minf(nearest, point.distance_to(ford))
	return nearest - shape.ford_width * 0.5
