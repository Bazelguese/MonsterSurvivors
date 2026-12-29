class_name CanyonChecksBorder
extends RefCounted
## I controlli del bordo (compito 4 del passo K2): domatore, mostri e orda si fermano sulla
## linea del canyon (il domatore anche prima, contro un ostacolo: K3a), e
## senza una linea al quadrato di data/config/arena.tres.
## Li chiama canyon_game_test.gd. Dentro o fuori si giudica sulla linea esatta, mai con la
## sola griglia; per l'orda, dal passo K4a, contano anche gli ostacoli.

## Quanti sono: li somma expected() di canyon_game_test.gd.
const CHECKS: int = 15
## Le spinte del domatore: gli otto versi dello schermo, ognuno con la camera girata di più,
## dalla parte che li sparge tutto attorno (dall'altra guarderebbero quasi tutti a nord-est).
const PUSH_SECONDS: float = 40.0
const PUSH_TURN: float = -25.0
const PUSHES: Array[Array] = [[&"move_up"], [&"move_up", &"move_right"], [&"move_right"],
		[&"move_right", &"move_down"], [&"move_down"], [&"move_down", &"move_left"],
		[&"move_left"], [&"move_left", &"move_up"]]
## Quante spinte devono arrivare alla linea: le altre finiscono prima, ferme contro un
## ostacolo (per quanti secondi si guarda che stia fermo).
const LEAST_ON_LINE: int = 4
const STILL_SECONDS: float = 1.0
const END_NEAR: float = 0.05
const SLIDE: float = 1.0
## La partita ferma contro il bordo: per quanto, e con quanti nemici in più.
const STAND_SECONDS: float = 20.0
const CROWD: int = 100
## Quanto può stare oltre la linea chi la segue esatta, e chi la segue sulla griglia (in celle:
## l'orda su una mappa senza i segni di rocce e acqua, vedi canyon_checks_horde.gd).
const EXACT_NEAR: float = 0.001
const GRID_NEAR: float = 0.75
const BORN: int = 300
const BORN_FROM_LINE: float = 2.0
const SQUARE_NEAR: float = 0.01
## Le domande dell'orda che guardano più celle attorno: chi sta a tiro e chi no, quanta vita,
## e quanto è stretta la griglia più alta che larga.
const ASK_NEAR: float = 2.0
const ASK_FAR: float = 12.0
const ASK_RADIUS: float = 3.0
const ASK_HP: float = 1000.0
const TALL_WIDTH: float = 30.0
## Nemici isolati che vanno dal domatore lungo il bordo: in quanti posti del contorno, quanti
## per lato e ogni quanto (in unità di linea), e a che distanza sono arrivati: il contatto,
## più uno davanti in fila contro la roccia. Con più nemici per lato la fila si allunga.
const ALONG_PLACES: int = 48
const ALONG_PER_SIDE: int = 2
const ALONG_GAP: float = 8.0
const ALONG_NEAR: float = 3.0


static func run(test: CanyonGameTest) -> void:
	# Prove lunghe che non guardano lo schermo: senza disegnare vanno molto più svelte.
	RenderingServer.render_loop_enabled = false
	# Il domatore da solo, con la telecamera: tutto il resto è fermo, anche il tempo della
	# run (ondate, boss).
	var modes: Dictionary[Node, Node.ProcessMode] = {}
	for node: Node in test.get_node(^"Main").get_children():
		if node != test._tamer and node != test._rig:
			modes[node] = node.process_mode
			node.process_mode = Node.PROCESS_MODE_DISABLED
	await _pushed_checks(test)
	test._horde.process_mode = modes[test._horde]
	await _along_check(test)
	for node: Node in modes:
		node.process_mode = modes[node]
	await _standing_checks(test)
	await _born_checks(test)
	_rewind_check(test)
	_arrive_check(test)
	_query_checks(test)
	await _square_checks(test)
	RenderingServer.render_loop_enabled = true


static func _pushed_checks(test: CanyonGameTest) -> void:
	var shape: MapShape = test._terrain.shape
	var on_line: int = 0
	var blocked: int = 0
	var slid: int = 0
	var worst: float = 0.0
	var ends := PackedStringArray()
	for push: Array in PUSHES:
		test._look_turned(PUSH_TURN)
		test._put_tamer(shape.start)
		await test._seconds(1.0)
		for action: StringName in push:
			Input.action_press(action)
		var touched := Vector2.INF
		var before := Vector2.INF
		var end: float = test._clock + PUSH_SECONDS
		while test._clock < end:
			await test.get_tree().process_frame
			var at: Vector2 = test._flat(test._tamer.global_position)
			worst = maxf(worst, _beyond(shape, at))
			if not touched.is_finite() and minf(_from_line(shape, at), _from_obstacles(shape, at)) < END_NEAR:
				touched = at
			if test._clock <= end - STILL_SECONDS:
				before = at
		for action: StringName in push:
			Input.action_release(action)
		var last: Vector2 = test._flat(test._tamer.global_position)
		if _from_line(shape, last) < END_NEAR:
			on_line += 1
		elif shape.is_free(last, false) and _from_obstacles(shape, last) < END_NEAR and before.distance_to(last) < END_NEAR:
			blocked += 1
		slid += int(touched.is_finite() and touched.distance_to(last) >= SLIDE)
		ends.append("(%.1f, %.1f)" % [last.x, last.y])
	test._look_turned(-PUSH_TURN * PUSHES.size())
	await test._seconds(1.0)
	test._check("il domatore spinto si ferma sulla linea, o prima contro un ostacolo",
			on_line >= LEAST_ON_LINE and on_line + blocked == PUSHES.size(),
			"%d e %d su %d: %s" % [on_line, blocked, PUSHES.size(), ", ".join(ends)])
	test._check("e non la passa a nessun fotogramma", worst <= EXACT_NEAR, "al massimo %.4f oltre" % worst)
	test._check("spinto di sbieco ci scivola lungo", slid * 2 >= PUSHES.size(), "%d volte su %d" % [slid, PUSHES.size()])


# Domatore fermo sulla linea, pochi nemici sulla linea ai suoi due lati: la folla non li
# spinge, quindi chi si pianta in una rientranza o in un angolo della griglia ci resta. Alle
# due bocche del torrente l'acqua ne separa qualcuno, che deve fare il giro.
static func _along_check(test: CanyonGameTest) -> void:
	var horde: Horde = test._horde
	var shape: MapShape = test._terrain.shape
	var line: PackedVector2Array = shape.stop_line()
	var length: float = 0.0
	for i: int in line.size() - 1:
		length += line[i].distance_to(line[i + 1])
	var arrived: int = 0
	var sent: int = 0
	var worst: float = 0.0
	var stopped := PackedStringArray()
	var roads := CanyonChecksHorde.Roads.new(shape, false)
	for place: int in ALONG_PLACES:
		var along: float = length * place / ALONG_PLACES
		var at: Vector2 = _on_line(line, along)
		test._put_tamer(at)
		await test._frames(2)
		horde._count = 0
		horde.spawn(ALONG_PER_SIDE * 2)
		roads.to(at)
		var longest: float = 0.0
		for i: int in horde._count:
			var steps: int = i / 2 + 1
			horde._pos[i] = _on_line(line, fposmod(along + ALONG_GAP * steps * (1 if i % 2 == 0 else -1), length))
			longest = maxf(longest, maxf(ALONG_GAP * ALONG_PER_SIDE, roads.from(shape.nearest_free(horde._pos[i], false))) / horde._speed[i])
		# Il doppio di quanto ci mette il più lontano a fare tutta la strada: chi scivola va
		# piano come la parte del passo che segue la roccia.
		await test._seconds(2.0 * longest if is_finite(longest) else 0.0)
		sent += horde._count
		for i: int in horde._count:
			var left: float = horde._pos[i].distance_to(at)
			worst = maxf(worst, left)
			if left <= ALONG_NEAR:
				arrived += 1
			else:
				stopped.append("%s verso %s" % [horde._pos[i], at])
	test._check("chi va dal domatore lungo il bordo arriva", sent == ALONG_PLACES * ALONG_PER_SIDE * 2 and arrived == sent,
			"%d su %d, il più lontano a %.1f; fermi: %s" % [arrived, sent, worst, ", ".join(stopped)])


# Una partita col domatore fermo contro il bordo, ai quattro lati.
static func _standing_checks(test: CanyonGameTest) -> void:
	var shape: MapShape = test._terrain.shape
	var bounds: Rect2 = shape.bounds()
	var middle: Vector2 = bounds.get_center()
	var monsters_off: float = 0.0
	var monsters_seen: int = 0
	var enemies_off: float = 0.0
	var fewest: int = 1 << 30
	var played: float = -test._horde._anim_time
	for side: Vector2 in [Vector2(middle.x, bounds.position.y), Vector2(bounds.end.x, middle.y),
			Vector2(middle.x, bounds.end.y), Vector2(bounds.position.x, middle.y)]:
		test._put_tamer(shape.nearest_inside(side))
		test._horde.spawn(CROWD)
		var most: int = 0
		var end: float = test._clock + STAND_SECONDS
		await test._frames(2)
		while test._clock < end:
			await test.get_tree().process_frame
			for i: int in test._squad.monsters.size():
				if test._squad._is_out(i) or not test._squad._views[i].visible:
					continue
				monsters_seen += 1
				monsters_off = maxf(monsters_off, _beyond(shape, test._squad._world_positions[i]))
				monsters_off = maxf(monsters_off, _beyond(shape, test._flat(test._squad._views[i].global_position)))
			enemies_off = maxf(enemies_off, _horde_inside(test._horde, shape))
			most = maxi(most, test._horde._on_screen)
		fewest = mini(fewest, most)
	played += test._horde._anim_time
	test._check("contro il bordo i mostri restano dentro", monsters_seen > 0 and monsters_off <= EXACT_NEAR,
			"al massimo %.4f oltre" % monsters_off)
	test._check("contro il bordo i nemici restano dentro, e fuori dagli ostacoli", enemies_off <= 0.0,
			"al massimo di %.3f dove non possono" % enemies_off)
	test._check("e intanto si gioca, coi nemici a schermo", fewest > 0 and played > STAND_SECONDS * 3.9,
			"%d a schermo nel lato più vuoto, %.0f secondi" % [fewest, played])


# L'anello in cui si nasce è più largo della distanza dal bordo.
static func _born_checks(test: CanyonGameTest) -> void:
	var shape: MapShape = test._terrain.shape
	var edge: Vector2 = shape.nearest_inside(Vector2(shape.bounds().end.x, shape.bounds().get_center().y))
	test._put_tamer(edge.move_toward(shape.start, BORN_FROM_LINE))
	await test._frames(2)
	var before: int = test._horde._count
	test._horde.spawn(BORN)
	var at_birth: float = _horde_inside(test._horde, shape, before)
	var born: int = test._horde._count - before
	await test._seconds(1.0)
	var later: float = _horde_inside(test._horde, shape)
	test._check("chi nasce accanto al bordo nasce dentro", born == BORN and at_birth <= 0.0
			and later <= 0.0, "%d nati, di %.4f dove non possono, dopo un secondo %.3f" % [born, at_birth, later])


# Il ritorno (una reazione) riporta un nemico dov'era: se lì non può stare, nel punto libero per il
# suo genere più vicino. Oltre la linea, in una roccia, in mezzo all'acqua (chi fluttua ci resta).
static func _rewind_check(test: CanyonGameTest) -> void:
	var horde: Horde = test._horde
	var shape: MapShape = test._terrain.shape
	var before: Array[Vector2] = [shape.bounds().end]
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.BORDER:
			before.append(obstacle.points[obstacle.points.size() / 2])
	var wrong := PackedStringArray()
	for floats: bool in [false, true]:
		test._empty_horde()
		horde.spawn(1, CanyonChecksHorde._kind(horde, floats))
		for place: Vector2 in before:
			for slot: int in horde._history_slots:
				horde._history[slot * horde._history_capacity] = place
			horde._rewind(0, Horde.HISTORY_STEP, Color.WHITE)
			var back: Vector2 = horde._pos[0]
			if not shape.is_free(back, floats) or not back.is_equal_approx(shape.nearest_free(place, floats)):
				wrong.append("%s da %s" % [back, place])
	test._check("chi torna indietro finisce dove può stare", horde._history_slots > 1 and before.size() > 2 and wrong.is_empty(),
			"%d posti, per chi cammina e chi fluttua; sbagliati: %s" % [before.size(), ", ".join(wrong)])


# Un mostro reclutato compare dove stava l'élite, che può essere un poco oltre la linea.
static func _arrive_check(test: CanyonGameTest) -> void:
	var shape: MapShape = test._terrain.shape
	var seen := PackedVector2Array()
	var note: Callable = func(_monster: int, at: Vector2) -> void: seen.append(at)
	test._squad.monster_arrived.connect(note)
	test._squad._arrive(0, shape.bounds().end)
	test._squad.monster_arrived.disconnect(note)
	test._check("chi arriva col patto compare dentro", seen.size() == 1 and _beyond(shape, seen[0]) <= EXACT_NEAR, "%s" % seen)


# Le tre domande che guardano un quadrato di celle, contro i lati sud ed est: sulla griglia
# del canyon e su una più alta che larga. Una domanda che esce dalla griglia si interrompe:
# lo si vede dalla risposta, che resta quella messa qui prima.
static func _query_checks(test: CanyonGameTest) -> void:
	var horde: Horde = test._horde
	var bounds: Rect2 = test._terrain.shape.bounds()
	var south := Vector2.ONE * -INF
	var east := Vector2.ONE * -INF
	for p: Vector2 in test._terrain.shape.stop_line():
		south = p if p.y > south.y else south
		east = p if p.x > east.x else east
	var cell: float = horde.config.grid_cell_size
	for tall: bool in [false, true]:
		var wrong := PackedStringArray()
		var size := Vector2i.ZERO
		for at: Vector2 in [south, east]:
			horde._grid = horde._new_grid()
			if tall:
				horde._grid = SpatialGrid.new(Rect2(at.x - TALL_WIDTH * 0.5, bounds.position.y, TALL_WIDTH, bounds.size.y).grow(cell),
						cell, horde.config.capacity)
			size = Vector2i(horde._grid.cols, horde._grid.rows)
			wrong.append_array(_wrong_answers(horde, at, Vector2.UP if at == south else Vector2.LEFT))
		test._check("le domande dell'orda contro il bordo, griglia %s" % ("alta" if tall else "del canyon"),
				wrong.is_empty() and (not tall or size.y > size.x), "%d x %d; sbagliate: %s" % [size.x, size.y, ", ".join(wrong)])
	horde._count = 0
	horde._grid = horde._new_grid()


# Tre nemici: il primo sul bordo, il secondo a tiro verso l'interno, il terzo lontano.
static func _wrong_answers(horde: Horde, at: Vector2, inward: Vector2) -> PackedStringArray:
	var wrong := PackedStringArray()
	horde._count = 0
	horde.spawn(3)
	var places: Array[Vector2] = [at, at + inward * ASK_NEAR, at + inward * ASK_FAR]
	horde._grid.clear()
	for i: int in 3:
		horde._pos[i] = places[i]
		horde._hp[i] = ASK_HP * (i + 1)
		horde._cell[i] = horde._grid.cell_of(places[i])
		horde._grid.next[i] = horde._grid.head[horde._cell[i]]
		horde._grid.head[horde._cell[i]] = i
	if horde.strongest_enemy_position(at, ASK_RADIUS) != places[1]:
		wrong.append("il più forte")
	horde._confuse_victim[0] = 2
	horde._pick_confused_victim(0, at, INF)
	if horde._confuse_victim[0] != 1:
		wrong.append("il bersaglio del confuso")
	# La scarica rimette a posto l'autore del colpo in corso, qui un numero qualsiasi.
	var source: int = horde._hit_source
	horde._hit_source = 77
	horde._discharges.append([at, 0, AttackInfo.SOURCE_NONE, null, 1.0, false])  # forza 1, e non corre agli altri carichi
	horde._flush_discharges()
	if horde._hit_source != 77 or horde._hp[1] >= ASK_HP * 2.0 or horde._hp[2] != ASK_HP * 3.0:
		wrong.append("la scarica")
	horde._hit_source = source
	# Nessuno a tiro: né un nemico, né l'origine.
	horde._hp[0] = 0.0
	horde._hp[1] = 0.0
	if horde.strongest_enemy_position(at, ASK_RADIUS) != Horde.NO_ENEMY:
		wrong.append("il più forte, senza nessuno")
	horde._confuse_victim[0] = 2
	horde._pick_confused_victim(0, at, INF)
	if horde._confuse_victim[0] != -1:
		wrong.append("il bersaglio del confuso, senza nessuno")
	return wrong


# Una mappa senza linea su cui fermarsi vale come nessuna mappa: il quadrato dell'arena.
static func _square_checks(test: CanyonGameTest) -> void:
	var tamer: Tamer = test._tamer
	var horde: Horde = test._horde
	var shape: MapShape = tamer.map_shape
	var bare := MapShape.new()
	tamer.map_shape = bare
	horde.map_shape = bare
	test._squad.map_shape = bare
	var half: float = tamer.arena.size * 0.5
	var limit: float = half - tamer.arena.edge_margin
	test._put_tamer(Vector2.ONE * (limit - 4.0))
	for action: StringName in [&"move_right", &"move_down"]:
		Input.action_press(action)
	await test._seconds(3.0)
	for action: StringName in [&"move_right", &"move_down"]:
		Input.action_release(action)
	var at: Vector2 = test._flat(tamer.global_position)
	test._check("senza linea il domatore si ferma al quadrato", at.distance_to(Vector2.ONE * limit) < SQUARE_NEAR, "%s" % at)
	horde.spawn(CROWD)
	await test._seconds(1.0)
	var furthest: float = 0.0
	var touching: int = 0
	for i: int in horde._count:
		if horde._hp[i] > 0.0:
			var side: float = maxf(absf(horde._pos[i].x), absf(horde._pos[i].y)) + horde._radius[i]
			furthest = maxf(furthest, side)
			touching += int(side > half - 1.0)
	var grid: SpatialGrid = horde._new_grid()
	var cells: int = ceili(tamer.arena.size / horde.config.grid_cell_size) + 2
	test._check("e l'orda anche", touching > 0 and furthest <= half + SQUARE_NEAR and grid.cols == cells and grid.head.size() == cells * cells,
			"%d contro il lato, al massimo a %.2f; griglia %d x %d" % [touching, furthest, grid.cols, grid.head.size() / grid.cols])
	# Per i mostri il quadrato non c'è: stanno dove li porta il loro movimento, anche oltre.
	var squad: Squad = test._squad
	var free: int = 0
	var fielded: int = 0
	for i: int in squad.monsters.size():
		if not squad._is_out(i):
			fielded += 1
			free += int(squad._world_positions[i].is_equal_approx(squad._tamer_pos + squad._offsets[i]))
	var outside: Vector2 = Vector2.ONE * tamer.arena.size
	test._check("e i mostri non li ferma niente", fielded > 0 and free == fielded and squad._inside(outside) == outside,
			"%d su %d al loro posto" % [free, fielded])
	tamer.map_shape = shape
	horde.map_shape = shape
	squad.map_shape = shape
	test._put_tamer(shape.start)
	await test._seconds(0.5)


# Il punto di una linea a una certa strada dal suo inizio.
static func _on_line(line: PackedVector2Array, along: float) -> Vector2:
	for i: int in line.size() - 1:
		var piece: float = line[i].distance_to(line[i + 1])
		if along <= piece:
			return line[i].move_toward(line[i + 1], along)
		along -= piece
	return line[-1]


# Di quanto un punto sta oltre la linea.
static func _beyond(shape: MapShape, p: Vector2) -> float:
	return shape.nearest_inside(p).distance_to(p)


static func _from_line(shape: MapShape, p: Vector2) -> float:
	return MapShape.nearest_on(p, shape.stop_line()).distance_to(p)


# Quanto manca al limite del più vicino ostacolo dentro il campo, per chi cammina.
static func _from_obstacles(shape: MapShape, p: Vector2) -> float:
	var least: float = INF
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.BORDER:
			var room: float = shape.water_room if obstacle.kind == MapObstacle.Kind.WATER else shape.rock_room
			least = minf(least, MapShape.nearest_on(p, obstacle.points).distance_to(p) - obstacle.radius - room)
	return least


# Di quanto sta dove non può (oltre la linea o in un ostacolo, secondo il suo genere) il
# nemico vivo messo peggio, dal posto `from` in poi. Chi è per aria non conta.
static func _horde_inside(horde: Horde, shape: MapShape, from: int = 0) -> float:
	var worst: float = 0.0
	for i: int in range(from, horde._count):
		if horde._hp[i] > 0.0 and not horde._is_airborne(i):
			worst = maxf(worst, shape.nearest_free(horde._pos[i], horde._floats(i)).distance_to(horde._pos[i]))
	return worst
