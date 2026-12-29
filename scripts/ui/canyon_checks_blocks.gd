class_name CanyonChecksBlocks
extends RefCounted
## Controlli del passo K3a di docs/PIANO_CANYON.md, compito 2: il domatore si ferma contro
## torrente, parete e massi, ci scivola lungo e passa il torrente solo dai guadi.
## Li lancia scripts/ui/canyon_game_test.gd, a partita cominciata. Posti e misure si
## chiedono alla mappa; la distanza dagli ostacoli è rifatta qui, sulla loro forma.

## Quanti sono: li somma expected() di canyon_game_test.gd.
const CHECKS: int = 12
## Quanto un punto può sembrare dentro un ostacolo per l'arrotondamento, e a quanto dal suo
## limite ci si dice appoggiati (unità).
const INSIDE_NEAR: float = 0.001
const AGAINST: float = 0.01
## Da quanto lontano si parte per spingere contro qualcosa.
const RUN_UP: float = 1.5
## Le spinte contro la riva: un posto ogni tante unità di torrente, per quanti secondi dritti
## e quanti di sbieco. Di sbieco va avanti almeno per questa parte della strada che farebbe
## senza riva.
const BANK_EVERY: float = 8.0
const BANK_SECONDS: float = 10.0
const SLANT_SECONDS: float = 1.0
const SLANT_SHARE: float = 0.35
## Lontano dagli spigoli di guadi e bocche, che hanno i loro controlli.
const BANK_ROOM: float = 12.0
## Gli spigoli del guado: quanto si spinge verso l'acqua (gradi dalla riva), per quanto, e
## per quanti secondi di fila si può stare fermi.
const FORD_SLANTS: Array[float] = [20.0, 45.0, 65.0]
const FORD_SECONDS: float = 6.0
const STILL_SECONDS: float = 0.25
## Le bocche: quanto ci si appoggia mentre si va via, per quanto, e quanta strada si fa.
const MOUTH_LEAN: float = 30.0
const MOUTH_SECONDS: float = 2.0
const MOUTH_AWAY: float = 4.0
const VIEWS: int = 8
const VIEW_SECONDS: float = 0.4
const VIEW_NEAR: float = 0.5  # gradi
const KEYS: Dictionary[StringName, Vector3] = {&"move_up": Vector3.FORWARD, &"move_down": Vector3.BACK,
		&"move_left": Vector3.LEFT, &"move_right": Vector3.RIGHT}


## Quello che si vede in tutte le spinte nel canyon, a ogni fotogramma.
class Seen:
	var frames: int = 0
	var worst_inside: float = 0.0  # di quanto dentro un ostacolo
	var worst_beyond: float = 0.0  # di quanto oltre il bordo
	var waded: int = 0  # volte in cui ha passato il torrente fuori dai guadi


static func run(test: CanyonGameTest) -> void:
	RenderingServer.render_loop_enabled = false
	await test._frames(2)
	# Il domatore da solo, con la telecamera.
	var modes: Dictionary[Node, Node.ProcessMode] = {}
	for node: Node in test.get_node(^"Main").get_children():
		if node != test._tamer and node != test._rig:
			modes[node] = node.process_mode
			node.process_mode = Node.PROCESS_MODE_DISABLED
	var turn: float = test._rig._turn
	var seen := Seen.new()
	await _bank_checks(test, seen)
	await _ford_checks(test, seen)
	await _mouth_check(test, seen)
	await _rock_checks(test, seen)
	await _view_check(test, seen)
	test._check("e a nessun fotogramma sta dentro un ostacolo o oltre il bordo", seen.frames > 0
			and seen.worst_inside <= INSIDE_NEAR and seen.worst_beyond <= INSIDE_NEAR,
			"%d fotogrammi, al massimo %.4f dentro e %.4f oltre" % [seen.frames, seen.worst_inside, seen.worst_beyond])
	await _borderless_checks(test)
	test._look_turned(turn - test._rig._turn)
	test._put_tamer(test._terrain.shape.start)
	for node: Node in modes:
		node.process_mode = modes[node]
	await test._seconds(1.0)
	RenderingServer.render_loop_enabled = true


# Contro la riva, lontano dai guadi: dritto non si passa, di sbieco si va avanti.
static func _bank_checks(test: CanyonGameTest, seen: Seen) -> void:
	var shape: MapShape = test._terrain.shape
	var speed: float = test._tamer.data.move_speed
	var tries: int = 0
	var touched: int = 0
	var slants: int = 0
	var least: float = INF
	var waded: int = seen.waded
	for obstacle: MapObstacle in _of_kind(shape, MapObstacle.Kind.WATER):
		var reach: float = _reach(shape, obstacle)
		for at: Vector2 in _along(obstacle.points, BANK_EVERY):
			if shape.nearest_inside(at) != at or MapShape.nearest_on(at, shape.stop_line()).distance_to(at) < BANK_ROOM \
					or _from_fords(shape, at) < BANK_ROOM:
				continue
			var along: Vector2 = _way(obstacle.points, at)
			for side: float in [-1.0, 1.0]:
				var out: Vector2 = along.orthogonal() * side
				var from: Vector2 = at + out * (reach + RUN_UP)
				if not shape.is_free(from, false):
					continue
				tries += 1
				var path: PackedVector2Array = await _push(test, seen, from, -out, BANK_SECONDS)
				var nearest: float = INF
				for p: Vector2 in path:
					nearest = minf(nearest, _gap(shape, obstacle, p))
				touched += int(nearest <= AGAINST)
				for way: Vector2 in [along, -along]:
					slants += 1
					path = await _push(test, seen, at + out * (reach + AGAINST), (way - out).normalized(), SLANT_SECONDS)
					least = minf(least, (path[-1] - path[0]).dot(way))
	test._check("spinto dritto contro il torrente il domatore non lo passa", tries > 0 and touched == tries and seen.waded == waded,
			"%d spinte, %d fino alla riva, %d passate" % [tries, touched, seen.waded - waded])
	test._check("spinto di sbieco va avanti lungo la riva", slants > 0 and least >= speed * SLANT_SECONDS * SLANT_SHARE,
			"%d spinte, la più corta avanza di %.2f" % [slants, least])


# I guadi: dritto da una riva all'altra, e di sbieco girando lo spigolo fra riva e guado.
static func _ford_checks(test: CanyonGameTest, seen: Seen) -> void:
	var shape: MapShape = test._terrain.shape
	var straight: int = 0
	var crossed: int = 0
	var corners: int = 0
	var turned: int = 0
	var steep: int = 0
	var longest: int = 0
	var failed := PackedStringArray()
	for ford: Vector2 in shape.fords:
		var stream: MapObstacle = _stream_at(shape, ford)
		var along: Vector2 = _way(stream.points, ford)
		var reach: float = _reach(shape, stream)
		for side: float in [-1.0, 1.0]:
			var out: Vector2 = along.orthogonal() * side
			straight += 1
			var path: PackedVector2Array = await _push(test, seen, ford + out * (reach + RUN_UP), -out,
					(reach + RUN_UP) * 2.0 / test._tamer.data.move_speed)
			crossed += int((path[-1] - ford).dot(-out) > reach)
			for way: Vector2 in [along, -along]:
				for slant: float in FORD_SLANTS:
					corners += 1
					var from: Vector2 = shape.nearest_free(ford - way * (shape.ford_width * 0.5 + RUN_UP) + out * (reach + AGAINST), false)
					var push: Vector2 = way * cos(deg_to_rad(slant)) - out * sin(deg_to_rad(slant))
					path = await _push(test, seen, from, push, FORD_SECONDS)
					# Girato lo spigolo si è nel guado. Chi spinge abbastanza di traverso arriva
					# all'altra riva; gli altri, com'è giusto, contro l'acqua alta in fondo al guado.
					# Lo dice la forma vera: il torrente curva.
					var goal: int = _waded_in(shape, path)
					if _leads_across(shape, stream, ford, from, push):
						steep += 1
						goal = _landed(shape, stream, path)
					turned += int(goal >= 0)
					longest = maxi(longest, _still(path, goal))
					if goal < 0:
						failed.append("%s a %.0f gradi" % [from, slant])
	test._check("dai guadi passa da una riva all'altra", straight > 0 and crossed == straight, "%d su %d" % [crossed, straight])
	test._check("negli spigoli dei guadi non si incastra", steep > 0 and steep < corners and turned == corners
			and longest <= STILL_SECONDS * Engine.physics_ticks_per_second,
			"%d girati su %d (%d fino all'altra riva), fermo al massimo %d fotogrammi; no: %s" % [turned, corners, steep, longest, ", ".join(failed)])


# Dove il torrente esce dal bordo: ci si infila nell'angolo fra riva e bordo, e se ne esce
# restando appoggiati all'una o all'altro.
static func _mouth_check(test: CanyonGameTest, seen: Seen) -> void:
	var shape: MapShape = test._terrain.shape
	var line: PackedVector2Array = shape.stop_line()
	var corners: int = 0
	var reached: int = 0
	var least: float = INF
	var ways := PackedStringArray()
	for obstacle: MapObstacle in _of_kind(shape, MapObstacle.Kind.WATER):
		var reach: float = _reach(shape, obstacle)
		for mouth: Vector2 in _mouths(shape, obstacle):
			var inward: Vector2 = _way(obstacle.points, mouth)
			if shape.nearest_inside(mouth + inward) != mouth + inward:
				inward = -inward
			for side: float in [-1.0, 1.0]:
				var out: Vector2 = inward.orthogonal() * side
				var from: Vector2 = shape.nearest_free(mouth + inward * reach * 2.0 + out * (reach + AGAINST), false)
				corners += 1
				# Prima verso fuori lungo la riva, poi via: appoggiato alla riva, e al bordo.
				for by_bank: bool in [true, false]:
					var path: PackedVector2Array = await _push(test, seen, from, _leaning(-inward, -out), MOUTH_SECONDS)
					reached += int(_gap(shape, obstacle, path[-1]) <= AGAINST and MapShape.nearest_on(path[-1], line).distance_to(path[-1]) <= AGAINST)
					# Il bordo può rientrare: si segue il suo verso lì, non la perpendicolare alla riva.
					var edge: Vector2 = _way(line, path[-1])
					edge = edge if edge.dot(out) > 0.0 else -edge
					path = await _push(test, seen, path[-1], _leaning(inward, -out) if by_bank else _leaning(edge, -inward), MOUTH_SECONDS)
					least = minf(least, path[0].distance_to(path[-1]))
					ways.append("%s->%s" % [path[0], path[-1]])
	test._check("alle bocche del torrente non si incastra", corners > 0 and reached == corners * 2 and least >= MOUTH_AWAY,
			"%d angoli, raggiunti %d volte su %d, la strada più corta per uscirne %.2f: %s" % [corners, reached, corners * 2, least, ", ".join(ways)])


# Parete e massi: contro il fianco più lungo, da una parte e dall'altra. Dritto si ferma,
# di sbieco gli gira attorno e finisce oltre.
static func _rock_checks(test: CanyonGameTest, seen: Seen) -> void:
	var shape: MapShape = test._terrain.shape
	var sides: int = 0
	var stopped: int = 0
	var rounds: int = 0
	var past: int = 0
	var worst: float = 0.0
	var failed := PackedStringArray()
	for rock: MapObstacle in _of_kind(shape, MapObstacle.Kind.ROCK):
		var reach: float = _reach(shape, rock)
		var flank: int = 0
		var length: float = 0.0
		for i: int in rock.points.size() - 1:
			length += rock.points[i].distance_to(rock.points[i + 1])
			if rock.points[i].distance_to(rock.points[i + 1]) > rock.points[flank].distance_to(rock.points[flank + 1]):
				flank = i
		var middle: Vector2 = (rock.points[flank] + rock.points[flank + 1]) * 0.5
		var along: Vector2 = rock.points[flank].direction_to(rock.points[flank + 1])
		for side: float in [-1.0, 1.0]:
			var out: Vector2 = along.orthogonal() * side
			sides += 1
			var path: PackedVector2Array = await _push(test, seen, middle + out * (reach + RUN_UP), -out, BANK_SECONDS * 0.2)
			var short: float = absf(_distance(path[-1], rock.points) - rock.radius - shape.rock_room)
			worst = maxf(worst, short)
			stopped += int(short <= AGAINST and _still(path, -1) > path.size() / 2)
			# Di sbieco rispetto alla roccia intera, che può essere piegata.
			var chord: Vector2 = rock.points[0].direction_to(rock.points[-1])
			var ahead: Vector2 = -chord.orthogonal() * side
			var far_side: float = -INF
			for p: Vector2 in rock.points:
				far_side = maxf(far_side, p.dot(ahead) + reach)
			for way: Vector2 in [chord, -chord]:
				rounds += 1
				path = await _push(test, seen, middle + out * (reach + AGAINST), (way + ahead).normalized(),
						(length + reach * 4.0) / (test._tamer.data.move_speed * SLANT_SHARE))
				var furthest: float = -INF
				for p: Vector2 in path:
					furthest = maxf(furthest, p.dot(ahead))
				past += int(furthest > far_side)
				if furthest <= far_side:
					failed.append("%s verso %s" % [middle, way + ahead])
	test._check("contro parete e massi si ferma alla distanza della mappa", sides > 0 and stopped == sides,
			"%d su %d, scarto massimo %.4f" % [stopped, sides, worst])
	test._check("e di sbieco ci gira attorno", rounds > 0 and past == rounds, "%d su %d; no: %s" % [past, rounds, ", ".join(failed)])


# I quattro tasti vanno dove dice la telecamera che si vede davvero.
static func _view_check(test: CanyonGameTest, seen: Seen) -> void:
	var worst: float = 0.0
	var tries: int = 0
	for view: int in VIEWS:
		test._look_turned(360.0 / VIEWS)
		await test._frames(2)
		for key: StringName in KEYS:
			var wanted: Vector2 = test._flat(test._rig.global_basis * KEYS[key]).normalized()
			test._put_tamer(test._terrain.shape.start)
			var path: PackedVector2Array = await _hold(test, seen, [key], VIEW_SECONDS)
			tries += 1
			worst = maxf(worst, 180.0 if path[0] == path[-1] else absf(rad_to_deg(wanted.angle_to(path[-1] - path[0]))))
	test._check("WASD segue ancora lo sguardo", tries > 0 and worst <= VIEW_NEAR, "%d spinte in %d versi, scarto massimo %.3f gradi" % [tries, VIEWS, worst])


# Una mappa con le rocce ma senza bordo: le rocce valgono, e il quadrato dell'arena anche.
# Senza mappa resta solo il quadrato.
static func _borderless_checks(test: CanyonGameTest) -> void:
	var tamer: Tamer = test._tamer
	var shape: MapShape = tamer.map_shape
	var limit: float = tamer.arena.size * 0.5 - tamer.arena.edge_margin
	var corner: Vector2 = Vector2.ONE * limit
	var lone := MapShape.new()
	lone.cell = shape.cell
	lone.rock_room = shape.rock_room
	# Una roccia nell'angolo, e una a cavallo del lato est che spingerebbe oltre il quadrato.
	var near := MapObstacle.new()
	near.points = [corner - Vector2(12.0, 12.0), corner - Vector2(12.0, 9.0)]
	near.radius = 1.5
	var astride := MapObstacle.new()
	astride.points = [corner - Vector2(1.0, 20.0)]
	astride.radius = 1.5
	lone.obstacles = [near, astride]
	tamer.map_shape = lone
	var seen := Seen.new()
	var from: Vector2 = near.points[0] + Vector2(-_reach(lone, near) - RUN_UP, 1.5)
	var path: PackedVector2Array = await _push(test, seen, from, Vector2.RIGHT, 2.0)
	var stop: float = _gap(lone, near, path[-1])
	path = await _push(test, seen, corner - Vector2(4.0, 4.0), Vector2.ONE.normalized(), 2.0)
	var at: Vector2 = path[-1]
	test._check("una roccia senza bordo ferma, e il quadrato vale ancora", absf(stop) <= AGAINST and at.distance_to(corner) <= AGAINST
			and seen.worst_inside <= INSIDE_NEAR, "a %.4f dal limite della roccia; nell'angolo %s" % [stop, at])
	# Contro la roccia a cavallo del lato: né dentro la roccia né fuori dal quadrato.
	path = await _push(test, seen, astride.points[0] - Vector2(0.0, _reach(lone, astride) + RUN_UP), Vector2(1.0, 2.0).normalized(), 2.0)
	var furthest: float = 0.0
	for p: Vector2 in path:
		furthest = maxf(furthest, p.x)
	var back: PackedVector2Array = await _push(test, seen, path[-1], Vector2(-1.0, -1.0).normalized(), 1.0)
	test._check("e fra roccia e quadrato non si passa e non ci si pianta", furthest <= limit and seen.worst_inside <= INSIDE_NEAR
			and _gap(lone, astride, path[-1]) <= RUN_UP and back[0].distance_to(back[-1]) > RUN_UP,
			"al massimo a %.3f su %.3f, %.4f dentro la roccia, e via per %.2f" % [furthest, limit, seen.worst_inside, back[0].distance_to(back[-1])])
	tamer.map_shape = null
	path = await _push(test, Seen.new(), from, Vector2.RIGHT, 4.0)
	var wanted := Vector2(limit, from.y)
	test._check("senza mappa conta solo il quadrato", path[-1].distance_to(wanted) <= INSIDE_NEAR, "%s, doveva essere %s" % [path[-1], wanted])
	tamer.map_shape = shape


# Mette il domatore in un punto, gira la telecamera perché "su" sia `way` e tiene premuto:
# dov'era a ogni fotogramma.
static func _push(test: CanyonGameTest, seen: Seen, from: Vector2, way: Vector2, seconds: float) -> PackedVector2Array:
	test._look_turned(wrapf(rad_to_deg(atan2(-way.x, -way.y)) - test._rig._turn, -180.0, 180.0))
	test._put_tamer(from)
	return await _hold(test, seen, [&"move_up"], seconds)


static func _hold(test: CanyonGameTest, seen: Seen, keys: Array[StringName], seconds: float) -> PackedVector2Array:
	var shape: MapShape = test._tamer.map_shape
	var path := PackedVector2Array([test._flat(test._tamer.global_position)])
	for key: StringName in keys:
		Input.action_press(key)
	var end: float = test._clock + seconds
	while test._clock < end:
		await test.get_tree().process_frame
		var at: Vector2 = test._flat(test._tamer.global_position)
		seen.frames += 1
		if shape != null:
			for obstacle: MapObstacle in shape.obstacles:
				if obstacle.kind != MapObstacle.Kind.BORDER:
					seen.worst_inside = maxf(seen.worst_inside, -_gap(shape, obstacle, at))
			seen.worst_beyond = maxf(seen.worst_beyond, shape.nearest_inside(at).distance_to(at))
			seen.waded += int(_wades(shape, path[-1], at))
		path.append(at)
	for key: StringName in keys:
		Input.action_release(key)
	return path


# --- La mappa, misurata qui -------------------------------------------------------

# Quanto manca al limite di un ostacolo per chi cammina (negativo: ci è dentro). Nel cerchio
# di un guado l'acqua non ferma.
static func _gap(shape: MapShape, obstacle: MapObstacle, p: Vector2) -> float:
	if obstacle.kind == MapObstacle.Kind.WATER and _from_fords(shape, p) <= shape.ford_width * 0.5:
		return INF
	return _distance(p, obstacle.points) - _reach(shape, obstacle)


static func _reach(shape: MapShape, obstacle: MapObstacle) -> float:
	return obstacle.radius + (shape.water_room if obstacle.kind == MapObstacle.Kind.WATER else shape.rock_room)


static func _distance(p: Vector2, points: PackedVector2Array) -> float:
	return p.distance_to(points[0] if points.size() == 1 else MapShape.nearest_on(p, points))


static func _from_fords(shape: MapShape, p: Vector2) -> float:
	var least: float = INF
	for ford: Vector2 in shape.fords:
		least = minf(least, p.distance_to(ford))
	return least


# Vero se un passo attraversa la corrente fuori dai guadi.
static func _wades(shape: MapShape, from: Vector2, to: Vector2) -> bool:
	for obstacle: MapObstacle in _of_kind(shape, MapObstacle.Kind.WATER):
		for i: int in obstacle.points.size() - 1:
			var hit: Variant = Geometry2D.segment_intersects_segment(from, to, obstacle.points[i], obstacle.points[i + 1])
			if hit != null and _from_fords(shape, hit) > shape.ford_width * 0.5:
				return true
	return false


# Il primo fotogramma dentro il cerchio di un guado (-1 = mai).
static func _waded_in(shape: MapShape, path: PackedVector2Array) -> int:
	for i: int in path.size():
		if _from_fords(shape, path[i]) < shape.ford_width * 0.5:
			return i
	return -1


# Vero se chi da `from` entra nel guado spingendo verso `push` finisce sull'altra riva: spinto lì
# dentro va nel punto del cerchio più avanti in quel verso, e da lì esce solo se appena fuori non
# c'è l'acqua alta.
static func _leads_across(shape: MapShape, stream: MapObstacle, ford: Vector2, from: Vector2, push: Vector2) -> bool:
	var beyond: Vector2 = ford + push * (shape.ford_width * 0.5 + AGAINST)
	return shape.is_free(beyond, false) and _landed(shape, stream, PackedVector2Array([from, beyond])) >= 0


# Il primo fotogramma in cui si è sull'altra riva, fuori dall'acqua (-1 = mai).
static func _landed(shape: MapShape, stream: MapObstacle, path: PackedVector2Array) -> int:
	var over: bool = false
	for i: int in path.size() - 1:
		for j: int in stream.points.size() - 1:
			if Geometry2D.segment_intersects_segment(path[i], path[i + 1], stream.points[j], stream.points[j + 1]) != null:
				over = not over
		if over and _distance(path[i + 1], stream.points) >= _reach(shape, stream):
			return i + 1
	return -1


# Per quanti fotogrammi di fila si sta fermi, fino al fotogramma `last` (-1 = tutti).
static func _still(path: PackedVector2Array, last: int) -> int:
	var longest: int = 0
	var now: int = 0
	for i: int in (path.size() - 1 if last < 0 else last):
		now = now + 1 if path[i].distance_to(path[i + 1]) <= INSIDE_NEAR else 0
		longest = maxi(longest, now)
	return longest


static func _of_kind(shape: MapShape, kind: MapObstacle.Kind) -> Array[MapObstacle]:
	return shape.obstacles.filter(func(obstacle: MapObstacle) -> bool: return obstacle.kind == kind)


static func _stream_at(shape: MapShape, p: Vector2) -> MapObstacle:
	var nearest: MapObstacle = null
	for obstacle: MapObstacle in _of_kind(shape, MapObstacle.Kind.WATER):
		if nearest == null or _distance(p, obstacle.points) < _distance(p, nearest.points):
			nearest = obstacle
	return nearest


# Il verso di una spezzata nel suo punto più vicino a `p`.
static func _way(points: PackedVector2Array, p: Vector2) -> Vector2:
	var way := Vector2.RIGHT
	var least: float = INF
	for i: int in points.size() - 1:
		var away: float = p.distance_to(Geometry2D.get_closest_point_to_segment(p, points[i], points[i + 1]))
		if away < least:
			least = away
			way = points[i].direction_to(points[i + 1])
	return way


# Dove la corrente attraversa la linea su cui ci si ferma.
static func _mouths(shape: MapShape, stream: MapObstacle) -> PackedVector2Array:
	var line: PackedVector2Array = shape.stop_line()
	var mouths := PackedVector2Array()
	for i: int in stream.points.size() - 1:
		for j: int in line.size() - 1:
			var hit: Variant = Geometry2D.segment_intersects_segment(stream.points[i], stream.points[i + 1], line[j], line[j + 1])
			if hit != null:
				mouths.append(hit)
	return mouths


# Un punto ogni `every` unità di una spezzata.
static func _along(points: PackedVector2Array, every: float) -> PackedVector2Array:
	var places := PackedVector2Array()
	var left: float = 0.0
	for i: int in points.size() - 1:
		var length: float = points[i].distance_to(points[i + 1])
		while left < length:
			places.append(points[i].move_toward(points[i + 1], left))
			left += every
		left -= length
	return places


# Un verso, piegato di MOUTH_LEAN verso un altro.
static func _leaning(way: Vector2, against: Vector2) -> Vector2:
	return way * cos(deg_to_rad(MOUTH_LEAN)) + against * sin(deg_to_rad(MOUTH_LEAN))
