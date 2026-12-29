class_name CanyonChecksHorde
extends RefCounted
## Controlli del passo K4a di docs/PIANO_CANYON.md: i nemici si fermano contro torrente,
## parete, massi e bordo, ognuno secondo il suo genere (chi fluttua passa sull'acqua).
## Li lancia scripts/ui/canyon_game_test.gd, a partita cominciata. Tutto il resto è fermo:
## l'orda va avanti a passi dati da qui. Nella prima parte ognuno va verso una meta sua
## (Horde._guides), così conta solo l'uscita del giro, non chi decide dove andare; nella seconda
## vanno tutti dal domatore, e contano la strada (HordeField), la folla e la fila ai guadi.

## Quanti sono: li somma expected() di canyon_game_test.gd.
const CHECKS: int = 43
const STEP: float = 1.0 / 60.0
const TOUGH: float = 1000000.0
## Le spinte contro ogni ostacolo: un posto ogni tante unità, da otto versi, da due unità
## prima del suo limite, per dieci secondi; ogni tanto anche un contraccolpo.
const PLACE_GAP: float = 8.0
const DIRECTIONS: int = 8
const RUN_UP: float = 2.0
const PUSH_SECONDS: float = 10.0
const SHOVE_EVERY: int = 60
const SHOVE: float = 3.0
const MARCH: float = 0.25
const MARCH_MOST: float = 12.0
const OUTWARD: float = 3.0
## Quanto più in là, verso la meta, non si può più stare: chi è così è appoggiato. Con la
## folla attorno a un masso qualcuno resta in seconda fila.
const AGAINST: float = 0.05
const LEAST_TOUCHING: float = 0.75
## Il torrente: lontano dai guadi e dal bordo, e quanto dista la meta dalla riva di là.
const BANK_ROOM: float = 14.0
const FAR_SIDE: float = 2.0
const CROSS_SECONDS: float = 12.0
const ARRIVED: float = 1.5
## Il contraccolpo: quanta strada chiede, quanta ne fa in un fotogramma, e di quanto può
## sbagliare dove finisce: il passo in cui tocca, e uno di scivolata per chi lo sfiora appena.
const KNOCK: float = 10.0
const KNOCK_AWAY: float = 5.0
const KNOCK_STEP: float = Horde.KNOCKBACK_SPEED * STEP
const KNOCK_NEAR: float = KNOCK_STEP * 2.0
const FLIGHT_SECONDS: float = 1.0
const FLIGHT_NEAR: float = 0.001
## La mappa senza linea: un ostacolo solo, giudicato dalla distanza dal suo centro.
const BARE_AT: Vector2 = Vector2(20.0, 20.0)
const BARE_RADIUS: float = 1.5
const BARE_ROOM: float = 1.0
## Chi paga il passo esatto: quanti nemici, quanto lontani da ogni segno, per quanti passi.
const PAYING: int = 100
const PAYING_CLEAR: float = 3.0
const PAYING_FRAMES: int = 30
## Quante volte si tira a sorte un posto prima di dire che la mappa non ne ha.
const PLACE_TRIES: int = 20000
## La strada da sola: quanti punti a caso, e quanti passi di mezza casella al massimo.
const ROAD_POINTS: int = 200
const ROAD_STEPS: int = 1000
const READY_SECONDS: float = 1.0
## Chi parte da dietro un ostacolo: quanti nemici per posto, quanto più della strada più corta
## può metterci, e a che distanza dal contatto è arrivato (uno davanti in fila).
const BEHIND: int = 6
const STREAM_PLACES: int = 4
const LATE: float = 2.5
const REACHED: float = 1.5
## Chi sta fermo: meno di tanta strada in due secondi, lontano dal domatore. Per un secondo può
## capitare: due che si danno il turno a uno spigolo.
const STILL: float = 0.4
const STILL_SECONDS: float = 2.0
const LEAN_SECONDS: float = 20.0
## Il domatore che si sposta di colpo.
const JUMP: float = 60.0
const JUMP_AWAY_SECONDS: float = 0.5
const JUMP_CROWD: int = 100
## La fila al guado: quanti, quanto lontano sta il domatore, entro quando e quanti sono passati,
## e fin dove dal guado chi non è passato è in coda.
const QUEUE: int = 300
const QUEUE_TAMER: float = 12.0
const QUEUE_SECONDS: float = 40.0
const QUEUE_PASSED: float = 0.9
const QUEUE_NEAR: float = 6.0
## Il giro di un guado: il domatore fermo tutto attorno, ogni tanti gradi, a queste distanze; e da
## dove parte chi va da lui, in cerchio dentro il guado e sulle due rive, ognuno per conto suo.
const ROUND_AT: Array[float] = [8.0, 12.0]
const ROUND_DEGREES: int = 3
const ROUND_STARTS: Array[float] = [0.0, 2.0, 7.0]
const ROUND_ROAD: float = 60.0
## Di quanto la riva ricordata può spostare chi è già in un punto libero: meno di un passo (il più
## lento ne fa 0,036 a fotogramma), se no lo terrebbe fermo.
const HELD: float = 0.03
## La folla dietro una lingua d'acqua: quanti, ed entro quanto sono arrivati tutti.
const JAM: int = 100
const JAM_SECONDS: float = 90.0
## Il mucchio accanto a un ostacolo: a quanto va un fotogramma e quanti nello stesso punto,
## abbastanza da lanciarli più lontano di quanto l'ostacolo è largo; e per quanto poco si
## guarda, meno di quanto ci vuole a fare il giro.
const PILES: Dictionary[float, int] = {1.0 / 60.0: 30, 1.0 / 20.0: 14}
const PILE_SECONDS: float = 0.5
## Il blocco della Fusione: quanti, quanto può spostarsi uno di loro in un fotogramma (in volte il
## suo passo: fa anche quello del blocco, e scivola), di quanto il blocco può sformarsi per strada,
## e quanti possono restarne fuori: attorno a un masso, chi ha la strada lunga uguale dalle due parti
## può fare l'altra; per il tempo, quanti nemici in tutto, in quante riprese di quanti fotogrammi, e quante
## volte il giro di sempre può costare.
const BLOCK: int = 12
const BLOCK_STRIDE: float = 2.0
const BLOCK_LOOSE: float = 1.5
const BLOCK_STRAYS: int = 1
const BLOCK_CROWD: int = 300
const BLOCK_TAKES: int = 6
const BLOCK_FRAMES: int = 40
const BLOCK_COST: float = 2.0
const BLOCK_SIGHT_FRAMES: int = 240
## Chi sta fermo accanto a un ostacolo: quanto sono lontani fra loro, perché la folla non li tocchi,
## per quanti fotogrammi si contano le domande, e ogni quanto si cerca un posto per chi fluttua.
const STILL_APART: float = 2.5
const STILL_FRAMES: int = 30
const STILL_GRID: float = 0.5
## La previsione di Perno: di quanto può sbagliare, e in quanti gradi stanno le spinte di chi è già
## appoggiato.
const FORECAST_NEAR: float = 0.5
const GRAZE: int = 14
## Chi è tirato verso un punto dove non si sta, o scappa contro un ostacolo: quanti, entro quanto
## si è fermato, e quanto può muoversi in un fotogramma chi è fermo.
const DRAWN: int = 60
const SETTLE_SECONDS: float = 4.0
const TREMBLE: float = 0.1
## E uno sull'altro: due sono ammucchiati se stanno a meno di questa parte della distanza a cui si
## toccano; e quanti in più che in campo aperto, per ogni nemico tirato.
const PILED: float = 0.5
const PILED_MORE: float = 0.01
const TERROR_AWAY: float = 6.0
const TERROR_STILL: float = 0.001
const TERROR_TIMES: int = 3
const MAELSTROM: TechniqueData = preload("res://data/moves/signatures/maelstrom.tres")
const LURE_MONSTER: MonsterData = preload("res://data/monsters/tartaruga_cyborg.tres")
const SANDSTORM: ReactionData = preload("res://data/reactions/tempesta_di_sabbia.tres")
## Due tiri insieme: quanto devono essere lontani perché le due folle non si incontrino, e di quanto
## può cambiare il posto di chi è nel primo.
const TWO_APART: float = 25.0
const SAME_PLACE: float = 0.0001
const RAMPART: TechniqueData = preload("res://data/moves/earth/rampart.tres")


## Una spinta: da dove, verso quale punto vietato.
class Push:
	var from: Vector2
	var target: Vector2

	func _init(start: Vector2, goal: Vector2) -> void:
		from = start
		target = goal


## La forma della mappa che conta le domande dell'orda.
class Counted extends MapShape:
	var marked: int = 0
	var exact: int = 0

	static func of(shape: MapShape) -> Counted:
		var counted := Counted.new()
		counted.copy(shape)
		return counted

	func copy(shape: MapShape) -> void:
		for property: Dictionary in shape.get_property_list():
			if property["usage"] & PROPERTY_USAGE_STORAGE and property["name"] in self and not (property["name"] as String).begins_with("resource") \
					and property["name"] != "script":
				set(property["name"], shape.get(property["name"]))

	func blocks(p: Vector2, floats: bool) -> bool:
		var answer: bool = super(p, floats)
		marked += int(answer)
		return answer

	func pushed_free(from: Vector2, p: Vector2, floats: bool) -> Vector2:
		var before: int = exact
		var answer: Vector2 = super(from, p, floats)
		exact = before + 1
		return answer

	# Un passo esatto ci passa una volta sola, anche quello lungo (stepped).
	func nearest_free(p: Vector2, floats: bool) -> Vector2:
		exact += 1
		return super(p, floats)


## E quella che conta quante volte uno di un blocco chiede se vede il centro.
class Sighted extends Counted:
	var group: Array = []
	var looks: int = 0

	static func of(shape: MapShape) -> Sighted:
		var sighted := Sighted.new()
		sighted.copy(shape)
		return sighted

	func reached(from: Vector2, to: Vector2, floats: bool) -> Vector2:
		looks += int(not group.is_empty() and to == group[0])
		return super(from, to, floats)


## Le strade più corte viste dal controllo, con una ricerca sua sulla forma esatta: le caselle da
## un'unità in cui si può stare, e quanta strada c'è da ognuna fino alla meta.
class Roads:
	var corner: Vector2
	var size: Vector2i
	var open := PackedByteArray()
	var lengths := PackedFloat32Array()

	func _init(shape: MapShape, floats: bool) -> void:
		corner = shape.bounds().position
		size = Vector2i(shape.bounds().size.ceil())
		for i: int in size.x * size.y:
			open.append(int(shape.is_free(center(i), floats)))

	func center(i: int) -> Vector2:
		return corner + Vector2(i % size.x + 0.5, i / size.x + 0.5)

	## Le strade fino a `goal`, cercate fino a tanta lunghezza.
	func to(goal: Vector2, longest: float = INF) -> void:
		lengths.resize(open.size())
		lengths.fill(INF)
		var queue := PackedInt32Array()
		var nearest: float = INF
		for i: int in open.size():
			if open[i] == 1:
				nearest = minf(nearest, center(i).distance_to(goal))
		for i: int in open.size():
			if open[i] == 1 and center(i).distance_to(goal) < nearest + 0.5:
				lengths[i] = center(i).distance_to(goal)
				queue.append(i)
		var at: int = 0
		while at < queue.size():
			var i: int = queue[at]
			at += 1
			if lengths[i] > longest:
				continue
			for y: int in range(-1, 2):
				for x: int in range(-1, 2):
					var column: int = i % size.x + x
					var row: int = i / size.x + y
					if column < 0 or row < 0 or column >= size.x or row >= size.y:
						continue
					var n: int = row * size.x + column
					var length: float = lengths[i] + Vector2(x, y).length()
					if open[n] == 1 and length < lengths[n] - 0.001:
						lengths[n] = length
						queue.append(n)

	## La strada da un punto: la casella aperta più comoda fra la sua e quelle attorno.
	func from(p: Vector2) -> float:
		var least: float = INF
		for y: int in range(-1, 2):
			for x: int in range(-1, 2):
				var at := Vector2i((p - corner).floor()) + Vector2i(x, y)
				if at.x >= 0 and at.y >= 0 and at.x < size.x and at.y < size.y:
					var i: int = at.y * size.x + at.x
					least = minf(least, lengths[i] + center(i).distance_to(p))
		return least


static func run(test: CanyonGameTest) -> void:
	RenderingServer.render_loop_enabled = false
	await test._frames(2)
	var modes: Dictionary[Node, Node.ProcessMode] = {}
	for node: Node in test.get_node(^"Main").get_children():
		modes[node] = node.process_mode
		node.process_mode = Node.PROCESS_MODE_DISABLED
	var horde: Horde = test._horde
	var shape: MapShape = horde.map_shape
	var speed: float = horde._sim_speed
	horde._sim_speed = 1.0
	test._empty_horde()
	_pushed_check(test, shape, false)
	await test._frames(1)
	_pushed_check(test, shape, true)
	await test._frames(1)
	_stream_checks(test, shape)
	_knock_checks(test, shape)
	_kind_check(test, shape)
	_lifted_check(test, shape)
	_flying_check(test, shape)
	_bare_check(test, shape)
	_old_bake_check(test, shape)
	_cost_check(test, shape)
	_still_check(test, shape)
	horde._guided = PackedByteArray()
	horde._guides = PackedVector2Array()
	var tamer: Vector2 = horde._tamer_pos
	await test._frames(1)
	_road_checks(test, shape)
	await test._frames(1)
	_memory_check(test, shape)
	_shore_check(test, shape)
	_behind_checks(test, shape)
	await test._frames(1)
	_leaning_check(test, shape)
	_jump_check(test, shape)
	var roads := Roads.new(shape, false)
	for ford: int in shape.fords.size():
		await test._frames(1)
		_round_check(test, shape, roads, ford)
		await test._frames(1)
		_crowd_check(test, shape, ford)
		await test._frames(1)
		_queue_check(test, shape, ford)
	_pile_checks(test, shape)
	await test._frames(1)
	_block_check(test, shape)
	await test._frames(1)
	_block_cost_check(test, shape)
	_block_sight_check(test, shape)
	_forecast_check(test, shape)
	_drawn_checks(test, shape)
	_two_pulls_check(test, shape)
	_barrier_check(test, shape)
	_terror_check(test, shape)
	horde._tamer_pos = tamer
	horde._sim_speed = speed
	test._empty_horde()
	for node: Node in modes:
		node.process_mode = modes[node]
	RenderingServer.render_loop_enabled = true
	await test._frames(2)


# Contro ogni ostacolo che ferma quel genere, da ogni verso: a nessun fotogramma qualcuno sta
# dove non può, e la spinta ci arriva davvero.
static func _pushed_check(test: CanyonGameTest, shape: MapShape, floats: bool) -> void:
	var horde: Horde = test._horde
	var pushes: Array[Push] = _pushes(shape, floats)
	_place(horde, pushes, floats)
	var wrong: int = 0
	var deepest: float = 0.0
	var worst := Vector2.INF
	var touching := PackedByteArray()
	touching.resize(horde._count)
	for frame: int in roundi(PUSH_SECONDS / STEP):
		if frame % SHOVE_EVERY == 0:
			for i: int in horde._count:
				horde._knock[i] = horde._pos[i].direction_to(pushes[i].target) * SHOVE
		horde._process(STEP)
		for i: int in horde._count:
			var p: Vector2 = horde._pos[i]
			if not shape.is_free(p, floats):
				wrong += 1
				var depth: float = p.distance_to(shape.nearest_free(p, floats))
				if depth > deepest:
					deepest = depth
					worst = p
			if touching[i] == 0 and not shape.is_free(p.move_toward(pushes[i].target, AGAINST), floats):
				touching[i] = 1
	var touched: int = touching.count(1)
	test._check("spinto contro ogni ostacolo, chi %s non sta mai dove non può" % ("fluttua" if floats else "cammina"),
			not pushes.is_empty() and horde._count == pushes.size() and wrong == 0 and touched >= pushes.size() * LEAST_TOUCHING,
			"%d spinti, %d arrivati contro; %d volte dentro, al massimo di %.3f in %s" % [pushes.size(), touched, wrong, deepest, worst])


# Dall'altra parte del torrente, lontano dai guadi: chi fluttua ci arriva, chi cammina resta
# sulla sua riva.
static func _stream_checks(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	for floats: bool in [true, false]:
		var pushes: Array[Push] = _crossings(shape)
		_place(horde, pushes, floats)
		var wrong: int = 0
		for frame: int in roundi(CROSS_SECONDS / STEP):
			horde._process(STEP)
			wrong += _not_free(horde, shape, floats)
		var arrived: int = 0
		var passed: int = 0
		for i: int in horde._count:
			arrived += int(horde._pos[i].distance_to(pushes[i].target) <= ARRIVED)
			passed += _stream_between(shape, pushes[i].from, horde._pos[i]) % 2
		var wanted: int = pushes.size() if floats else 0
		test._check("chi %s" % ("fluttua attraversa il torrente" if floats else "cammina non attraversa il torrente fuori dai guadi"),
				pushes.size() > 1 and arrived == wanted and passed == wanted and wrong == 0,
				"%d mandati, %d arrivati, %d sull'altra riva, %d volte dentro" % [pushes.size(), arrived, passed, wrong])


# Un contraccolpo contro un ostacolo finisce lì, e non resta strada da fare; uno che se ne
# allontana la fa tutta.
static func _knock_checks(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var pushes: Array[Push] = _pushes(shape, false, 1)
	_place(horde, pushes, false)
	var ended := PackedInt32Array()
	ended.resize(pushes.size())
	var off: float = 0.0
	var late: int = 0
	for i: int in horde._count:
		horde._guides[i] = pushes[i].from
		horde._knock[i] = pushes[i].from.direction_to(pushes[i].target) * KNOCK
	var most: int = ceili(KNOCK / KNOCK_STEP)
	for frame: int in most:
		horde._process(STEP)
		for i: int in horde._count:
			if ended[i] > 0 or horde._knock[i] != Vector2.ZERO:
				continue
			ended[i] = frame + 1
			var wall: Vector2 = shape.reached(pushes[i].from, pushes[i].target, false)
			off = maxf(off, horde._pos[i].distance_to(wall))
			late += int((frame + 1) * KNOCK_STEP > pushes[i].from.distance_to(wall) + KNOCK_NEAR)
	test._check("respinto contro un ostacolo si ferma lì, e non spinge più", pushes.size() > 1 and not ended.has(0)
			and late == 0 and off <= KNOCK_NEAR,
			"%d respinti, %d ancora in spinta, %d fermi in ritardo, al massimo a %.2f dal limite" % [pushes.size(), ended.count(0), late, off])
	# Dal limite, verso fuori.
	var starts := PackedVector2Array()
	for i: int in horde._count:
		var wall: Vector2 = shape.reached(pushes[i].from, pushes[i].target, false)
		starts.append(wall)
		horde._pos[i] = wall
		horde._guides[i] = pushes[i].from
		horde._knock[i] = wall.direction_to(pushes[i].from) * KNOCK_AWAY
	var farthest := PackedFloat32Array()
	farthest.resize(starts.size())
	for frame: int in ceili(KNOCK_AWAY / KNOCK_STEP):
		horde._process(STEP)
		for i: int in horde._count:
			farthest[i] = maxf(farthest[i], horde._pos[i].distance_to(starts[i]))
	var whole: int = 0
	var open: int = 0
	for i: int in starts.size():
		var end: Vector2 = starts[i] + starts[i].direction_to(pushes[i].from) * KNOCK_AWAY
		if shape.reached(starts[i], end, false) == end:
			open += 1
			whole += int(farthest[i] >= KNOCK_AWAY - KNOCK_STEP)
	test._check("e respinto via dall'ostacolo fa tutta la strada", open > 1 and whole == open, "%d su %d" % [whole, open])


# La specie può cambiare da vivi: chi stava sull'acqua e non fluttua più va a riva.
static func _kind_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var pushes: Array[Push] = _afloat(shape)
	_place(horde, pushes, true)
	for frame: int in 5:
		horde._process(STEP)
	var moved: float = 0.0
	for i: int in horde._count:
		moved = maxf(moved, horde._pos[i].distance_to(pushes[i].from))
		horde._type[i] = _kind(horde, false)
	horde._process(STEP)
	var wrong: int = _not_free(horde, shape, false)
	test._check("chi smette di fluttuare sull'acqua va a riva", horde._count > 1 and moved < AGAINST and wrong == 0,
			"%d sull'acqua, spostati di %.3f; poi %d ancora in acqua" % [horde._count, moved, wrong])


# Sollevato in aria (Corrente ascensionale) sopra l'acqua: nessuno lo tira a riva finché è su.
static func _lifted_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var pushes: Array[Push] = _afloat(shape)
	_place(horde, pushes, false)
	for i: int in horde._count:
		horde._lift_left[i] = FLIGHT_SECONDS
		horde._lift_total[i] = FLIGHT_SECONDS
	horde._m33a_on = true
	var moved: float = 0.0
	for frame: int in roundi(FLIGHT_SECONDS / STEP) - 2:
		horde._process(STEP)
		for i: int in horde._count:
			moved = maxf(moved, horde._pos[i].distance_to(pushes[i].from))
	for frame: int in 5:
		horde._process(STEP)
	var wrong: int = _not_free(horde, shape, false)
	test._check("chi è sollevato in aria resta sopra l'acqua, e ricade a riva", horde._count > 1 and moved <= FLIGHT_NEAR and wrong == 0,
			"%d sollevati, spostati di %.3f; ricaduti in acqua %d" % [horde._count, moved, wrong])
	test._empty_horde()


# Un élite che salta il torrente: in volo sta dove dice il salto, non a riva.
static func _flying_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var crossings: Array[Push] = _crossings(shape)
	if crossings.is_empty():
		test._check("un élite in volo non lo ferma niente", false, "nessun torrente da saltare")
		return
	var jump: Push = crossings[0]
	for kind: int in horde.enemy_types.size():
		if horde._kind_is_elite[kind] == 1 and horde._kind_floats[kind] == 0:
			horde.on_elite_requested(horde.enemy_types[kind])
			break
	if horde._count != 1:
		test._check("un élite in volo non lo ferma niente", false, "nessun élite")
		return
	horde._pos[0] = jump.from
	horde._attack_damage[0] = 0.0
	horde._pin_left[0] = INF
	horde._elite_moves[horde._elite_id[0]] = [jump.from, jump.target, 0.0, FLIGHT_SECONDS, 0.0, 1.0, PackedFloat32Array()]
	var off: float = 0.0
	var over: int = 0
	for frame: int in roundi(FLIGHT_SECONDS / STEP):
		horde._process(STEP)
		off = maxf(off, horde._pos[0].distance_to(jump.from.lerp(jump.target, minf((frame + 1) * STEP / FLIGHT_SECONDS, 1.0))))
		over += int(not shape.is_free(horde._pos[0], false))
	horde._elite_moves.clear()
	test._check("un élite in volo non lo ferma niente", off <= FLIGHT_NEAR and over > 0,
			"%d fotogrammi sull'acqua, al massimo a %.3f dal salto" % [over, off])
	test._empty_horde()


# Una mappa senza linea su cui fermarsi, ma con un ostacolo: vale il quadrato dell'arena, e
# l'ostacolo ferma lo stesso.
static func _bare_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var rock := MapObstacle.new()
	rock.points = PackedVector2Array([BARE_AT])
	rock.radius = BARE_RADIUS
	var bare := MapShape.new()
	bare.cell = shape.cell
	bare.rock_room = BARE_ROOM
	bare.obstacles = [rock]
	horde.map_shape = bare
	var pushes: Array[Push] = []
	for k: int in DIRECTIONS:
		var way: Vector2 = Vector2.from_angle(TAU * k / DIRECTIONS)
		pushes.append(Push.new(BARE_AT + way * (BARE_RADIUS + BARE_ROOM + RUN_UP), BARE_AT))
	# E uno contro il lato del quadrato.
	var half: float = horde.arena.size * 0.5
	pushes.append(Push.new(Vector2(half - RUN_UP, 0.0), Vector2(half + OUTWARD, 0.0)))
	_place(horde, pushes, true)
	var closest: float = INF
	var side: float = 0.0
	for frame: int in roundi(PUSH_SECONDS / STEP):
		horde._process(STEP)
		for i: int in horde._count:
			closest = minf(closest, horde._pos[i].distance_to(BARE_AT))
			side = maxf(side, horde._pos[i].x + horde._radius[i])
	horde.map_shape = shape
	var limit: float = BARE_RADIUS + BARE_ROOM
	test._check("senza linea un ostacolo ferma lo stesso, e il quadrato anche", closest >= limit and closest < limit + AGAINST
			and side <= half + FLIGHT_NEAR and side > half - AGAINST, "il più vicino a %.3f, limite %.1f; al lato %.3f di %.1f" % [closest, limit, side, half])


# Una mappa sfornata prima dei segni di rocce e acqua vale come prima: ferma solo il bordo.
static func _old_bake_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var image: Image = shape.walk_image.get_image()
	image.convert(Image.FORMAT_R8)
	var cells: PackedByteArray = image.get_data()
	for k: int in cells.size():
		cells[k] = int(cells[k] == MapShape.OUTSIDE)
	var old: MapShape = shape.duplicate()
	old.walk_image = ImageTexture.create_from_image(Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_R8, cells))
	horde.map_shape = old
	var pushes: Array[Push] = _crossings(shape)
	var crossing: int = pushes.size()
	pushes.append_array(_border_pushes(shape, false, DIRECTIONS))
	_place(horde, pushes, false)
	var beyond: float = 0.0
	for frame: int in roundi(PUSH_SECONDS / STEP):
		horde._process(STEP)
		for i: int in range(crossing, horde._count):
			beyond = maxf(beyond, shape.nearest_inside(horde._pos[i]).distance_to(horde._pos[i]))
	var passed: int = 0
	for i: int in crossing:
		passed += _stream_between(shape, pushes[i].from, horde._pos[i]) % 2
	horde.map_shape = shape
	test._check("una mappa senza i segni ferma solo al bordo, come prima", not old.has_marks() and passed == crossing
			and pushes.size() > crossing and beyond <= shape.cell * CanyonChecksBorder.GRID_NEAR,
			"%d su %d oltre il torrente; %d contro il bordo, al massimo %.3f oltre" % [passed, crossing, pushes.size() - crossing, beyond])


# Il passo esatto, che è caro, lo fa solo chi finirebbe in una cella segnata.
static func _cost_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var counted: Counted = Counted.of(shape)
	horde.map_shape = counted
	# In campo aperto: verso un punto lì vicino, lontano da ogni segno.
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var bounds: Rect2 = shape.bounds()
	var clear: Array[Push] = []
	for _try: int in PLACE_TRIES:
		if clear.size() == PAYING:
			break
		var p := Vector2(dice.randf_range(bounds.position.x, bounds.end.x), dice.randf_range(bounds.position.y, bounds.end.y))
		var near_mark: bool = shape.blocks(p, false)
		for ring: float in [0.33, 0.67, 1.0]:
			for k: int in DIRECTIONS * 2:
				near_mark = near_mark or shape.blocks(p + Vector2.from_angle(PI * k / DIRECTIONS) * PAYING_CLEAR * ring, false)
		if not near_mark:
			clear.append(Push.new(p, p + Vector2.from_angle(dice.randf_range(0.0, TAU)) * PAYING_CLEAR * 0.5))
	_place(horde, clear, false)
	counted.exact = 0
	counted.marked = 0
	for frame: int in PAYING_FRAMES:
		horde._update_enemies(STEP)
	var far: int = counted.exact
	var far_marked: int = counted.marked
	# E contro gli ostacoli.
	_place(horde, _pushes(shape, false, 1), false)
	counted.exact = 0
	counted.marked = 0
	for frame: int in PAYING_FRAMES:
		horde._update_enemies(STEP)
	horde.map_shape = shape
	test._check("il passo esatto lo paga solo chi sta accanto a un ostacolo", clear.size() == PAYING and far == 0 and far_marked == 0
			and counted.exact > 0 and counted.exact == counted.marked,
			"%d in campo aperto: %d in %d fotogrammi; accanto agli ostacoli %d, celle segnate %d" % [
			clear.size(), far, PAYING_FRAMES, counted.exact, counted.marked])


# Chi sta fermo accanto a un ostacolo chiede alla mappa una volta sola; ma se è messo altrove a mano,
# o smette di fluttuare (cambia specie, va a terra), chiede di nuovo.
static func _still_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var counted: Counted = Counted.of(shape)
	horde.map_shape = counted
	# Contro ogni ostacolo, ognuno per conto suo.
	var places: Array[Push] = []
	for push: Push in _pushes(shape, false, 1):
		_add_apart(places, Push.new(shape.reached(push.from, push.target, false), push.target))
	_place(horde, places, false)
	_stun_all(horde)
	counted.exact = 0
	horde._process(STEP)
	var asked_first: int = counted.exact
	counted.exact = 0
	for frame: int in STILL_FRAMES:
		horde._process(STEP)
	var asked_later: int = counted.exact
	for i: int in horde._count:
		horde._pos[i] = places[i].target
	horde._process(STEP)
	var wrong: int = _not_free(horde, shape, false)
	# Sull'acqua, dove anche per chi fluttua la mappa ha un segno.
	var afloat: Array[Push] = []
	var bounds: Rect2 = shape.bounds()
	for y: int in int(bounds.size.y / STILL_GRID):
		for x: int in int(bounds.size.x / STILL_GRID):
			var p: Vector2 = bounds.position + Vector2(x, y) * STILL_GRID
			if shape.blocks(p, true) and shape.is_free(p, true) and not shape.is_free(p, false):
				_add_apart(afloat, Push.new(p, p))
	_place(horde, afloat, true)
	_stun_all(horde)
	for frame: int in 2:
		horde._process(STEP)
	var on_water: int = _not_free(horde, shape, false)
	for i: int in horde._count:
		if i % 2 == 0:
			horde._type[i] = _kind(horde, false)
		else:
			horde._lay_down(i)
	horde._process(STEP)
	var left: int = _not_free(horde, shape, false)
	horde.map_shape = shape
	test._check("chi sta fermo accanto a un ostacolo chiede alla mappa una volta sola, finché non cambia qualcosa",
			places.size() > 1 and asked_first == places.size() and asked_later == 0 and wrong == 0
			and afloat.size() > 1 and on_water == afloat.size() and left == 0,
			"%d fermi: %d domande, poi %d in %d fotogrammi; messi nell'ostacolo ne restano dentro %d; %d sull'acqua, che non fluttuano più: ne restano %d" % [
			places.size(), asked_first, asked_later, STILL_FRAMES, wrong, afloat.size(), left])
	test._empty_horde()


# Aggiunge un posto, se è lontano da quelli che ci sono già.
static func _add_apart(places: Array[Push], place: Push) -> void:
	for other: Push in places:
		if other.from.distance_to(place.from) < STILL_APART:
			return
	places.append(place)


static func _stun_all(horde: Horde) -> void:
	for i: int in horde._count:
		horde._status[i] = Horde.STATUS_STUN
		horde._stun_left[i] = INF


# --- Verso il domatore --------------------------------------------------------------

# La strada da sola, senza orda: dal posto della partenza e appoggiati a una riva.
static func _road_checks(test: CanyonGameTest, shape: MapShape) -> void:
	var config: HordeConfig = test._horde.config
	var field := HordeField.new()
	field.setup(shape, config.field_reach, config.field_cells_per_frame)
	test._check("senza una strada pronta si va dritti", not field.is_ready()
			and field.heading(shape.start, false) == Vector2.ZERO and field.way(shape.start, false) == INF)
	var goals := PackedVector2Array([shape.start])
	for push: Push in _crossings(shape).slice(0, 1):
		goals.append(shape.reached(push.from, push.target, false))
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for floats: bool in [false, true]:
		var asked: int = 0
		var turned: int = 0
		var lost: int = 0
		var closed: int = 0
		var longer: int = 0
		var beyond: int = 0
		var shut: int = MapShape.ROUTE_NO_FLOAT if floats else MapShape.ROUTE_NO_WALK
		for goal: Vector2 in goals:
			_wait_road(field, goal)
			for p: Vector2 in _free_points(shape, dice, ROAD_POINTS / goals.size(), floats, shape.bounds()):
				if maxf(absf(p.x - goal.x), absf(p.y - goal.y)) > config.field_reach + shape.route_cell():
					beyond += int(field.heading(p, floats) != Vector2.ZERO or field.way(p, floats) != INF)
					continue
				if shape.routes()[shape.route_index(p)] & shut != 0 or field.way(p, floats) == INF:
					continue
				asked += 1
				turned += int(field.heading(p, floats) != Vector2.ZERO)
				var half: float = shape.route_cell() * 0.5
				var at: Vector2 = p
				for k: int in ROAD_STEPS:
					if at.distance_to(goal) <= half:
						break
					var before: float = field.way(at, floats)
					var heading: Vector2 = field.heading(at, floats)
					at += (heading if heading != Vector2.ZERO else at.direction_to(goal)) * half
					# Appoggiato alla riva il domatore è in una casella chiusa: le ultime non contano.
					closed += int(shape.routes()[shape.route_index(at)] & shut != 0 and before > shape.route_cell() * 2.0)
					longer += int(field.way(at, floats) > before)
				lost += int(at.distance_to(goal) > half)
		test._check("seguendo la strada chi %s arriva dal domatore" % ("fluttua" if floats else "cammina"),
				goals.size() > 1 and asked > ROAD_POINTS / 4 and turned > 0 and lost == 0 and closed == 0 and longer == 0 and beyond == 0,
				"%d punti, %d col giro da fare; %d persi, %d passi in caselle chiuse, %d che allungano la strada; fuori dalla finestra %d risposte" % [
				asked, turned, lost, closed, longer, beyond])


# Le risposte che il campo ricorda per posto nell'elenco: l'orda toglie, scambia e trasforma i
# nemici, il domatore salta. Chi si trova altrove, o è di un altro genere, ne ha subito una sua;
# e dopo REMEMBERED giri sono tutte quelle giuste, anche con la strada rifatta.
static func _memory_check(test: CanyonGameTest, shape: MapShape) -> void:
	var config: HordeConfig = test._horde.config
	var field := HordeField.new()
	field.setup(shape, config.field_reach, config.field_cells_per_frame)
	var goal: Vector2 = shape.fords[0]
	_wait_road(field, goal)
	var dice := RandomNumberGenerator.new()
	dice.seed = 21
	var points := PackedVector2Array()
	for p: Vector2 in _free_points(shape, dice, PLACE_TRIES, false, Rect2(goal, Vector2.ZERO).grow(config.field_reach * 0.5)):
		if shape.blocks(p, false):
			points.append(p)
	var kinds := PackedInt32Array()
	kinds.resize(points.size())
	var genders := PackedByteArray([0, 1])
	var headings := PackedVector2Array()
	headings.resize(points.size())
	var ways := PackedFloat32Array()
	ways.resize(points.size())
	field.look(points, kinds, genders, points.size(), headings, ways)
	# Chi è caduto lascia il posto all'ultimo, e uno su tre cambia genere.
	var places: PackedVector2Array = points.duplicate()
	places.reverse()
	for i: int in kinds.size():
		kinds[i] = int(i % 3 == 0)
	field.look(places, kinds, genders, places.size(), headings, ways)
	var moved: int = 0
	var wrong: int = 0
	for i: int in places.size():
		if places[i].distance_to(points[i]) > HordeField.REMEMBERED_NEAR * shape.route_cell():
			moved += 1
			wrong += int(headings[i] != field.heading(places[i], kinds[i] == 1))
	# Il domatore salta, e la strada si rifà.
	_wait_road(field, shape.nearest_free(goal + Vector2(config.field_reach * 0.6, 0.0), false))
	for k: int in HordeField.REMEMBERED:
		field.look(places, kinds, genders, places.size(), headings, ways)
	var old: int = 0
	for i: int in places.size():
		old += int(headings[i] != field.heading(places[i], kinds[i] == 1))
	test._check("chi prende il posto di un altro nell'elenco non ne eredita la strada", moved > ROAD_POINTS / 2 and wrong == 0 and old == 0,
			"%d posti accanto agli ostacoli, %d scambiati; %d con la strada di un altro; dopo il salto %d con quella vecchia" % [
			places.size(), moved, wrong, old])


# La riva ricordata per la folla: il punto è sempre libero, vicinissimo a quello giusto e mai oltre
# una lingua d'acqua.
static func _shore_check(test: CanyonGameTest, shape: MapShape) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 22
	var asked: int = 0
	var inside: int = 0
	var worst: float = 0.0
	var held: float = 0.0
	for floats: bool in [false, true]:
		for push: Push in _pushes(shape, floats):
			var from: Vector2 = shape.reached(push.from, push.target, floats)
			for k: int in DIRECTIONS:
				var p: Vector2 = from + Vector2.from_angle(dice.randf_range(0.0, TAU)) * dice.randf_range(0.0, 0.4)
				var near: Vector2 = shape.pushed_free(from, p, floats)
				if shape.is_free(p, floats):
					held = maxf(held, near.distance_to(p))
					continue
				asked += 1
				inside += int(not shape.is_free(near, floats))
				worst = maxf(worst, near.distance_to(p) - shape.nearest_free(p, floats).distance_to(p))
	test._check("spinti contro una riva si resta in un punto libero, e lì accanto", asked > ROAD_POINTS and inside == 0 and worst < AGAINST * 2.0
			and held < HELD, "%d spinte, %d dentro, al massimo %.3f più in là del punto più vicino; chi era già in un punto libero spostato di %.3f" % [
			asked, inside, worst, held])


# Domatore da una parte, nemici dall'altra, per ogni ostacolo: arrivano, e senza perdersi. Chi
# cammina parte da dietro ogni ostacolo; chi fluttua, dall'altra riva, ci va dritto.
static func _behind_checks(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var roads := Roads.new(shape, false)
	var sent: int = 0
	var worst: float = 0.0
	var wrong: int = 0
	var stopped := PackedStringArray()
	for push: Push in _opposites(shape):
		roads.to(push.target)
		_send(horde, push.target, _around_point(shape, push.from, BEHIND, false), false)
		var longest: float = 0.0
		var limits := PackedFloat32Array()
		for i: int in horde._count:
			limits.append(LATE * roads.from(horde._pos[i]) / horde._speed[i])
			longest = maxf(longest, limits[i])
		sent += horde._count
		var arrived := PackedByteArray()
		arrived.resize(horde._count)
		var clock: float = 0.0
		while clock <= longest and arrived.has(0):
			horde._process(STEP)
			clock += STEP
			for i: int in horde._count:
				wrong += int(not shape.is_free(horde._pos[i], false))
				if arrived[i] == 0 and clock <= limits[i] and _has_reached(horde, i):
					arrived[i] = 1
					worst = maxf(worst, clock / limits[i] * LATE)
		for i: int in horde._count:
			if arrived[i] == 0:
				stopped.append("%s verso %s" % [horde._pos[i].round(), push.target.round()])
	test._check("da dietro ogni ostacolo chi cammina arriva dal domatore", sent > BEHIND and stopped.is_empty() and wrong == 0,
			"%d mandati, il più lento in %.2f volte la strada più corta; %d volte dentro; fermi: %s" % [sent, worst, wrong, ", ".join(stopped)])
	var off: float = 0.0
	var over: int = 0
	var crossings: Array[Push] = _crossings(shape)
	for push: Push in crossings:
		_send(horde, push.target, [push.from], true)
		for frame: int in roundi(CROSS_SECONDS / STEP):
			horde._process(STEP)
			off = maxf(off, horde._pos[0].distance_to(Geometry2D.get_closest_point_to_segment(horde._pos[0], push.from, push.target)))
		over += int(_has_reached(horde, 0))
	test._check("chi fluttua passa l'acqua in linea retta", crossings.size() > 1 and over == crossings.size() and off < AGAINST,
			"%d su %d, al massimo a %.3f dalla linea" % [over, crossings.size(), off])


# Il domatore appoggiato alle due rive: la strada è pronta entro un secondo, anche col gioco
# fermo, e nessuno resta piantato.
static func _leaning_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var crossings: Array[Push] = _crossings(shape)
	var ready: float = 0.0
	var still: int = 0
	var places: int = 0
	var where := PackedStringArray()
	for k: int in mini(crossings.size(), STREAM_PLACES) * 2:
		var push: Push = crossings[(k / 2) * crossings.size() / STREAM_PLACES]
		var from: Vector2 = push.from if k % 2 == 0 else push.target
		var to: Vector2 = push.target if k % 2 == 0 else push.from
		var bank: Vector2 = shape.reached(from, to, false)
		places += int(shape.routes()[shape.route_index(bank)] & MapShape.ROUTE_NO_WALK != 0)
		horde._field = null
		horde._sim_speed = 0.0
		_send(horde, bank, _around_point(shape, to, BEHIND, false), false)
		var clock: float = 0.0
		while clock < READY_SECONDS * 2.0 and (horde._field == null or not horde._field.is_ready()):
			horde._process(STEP)
			clock += STEP
		ready = maxf(ready, clock)
		horde._sim_speed = 1.0
		var before: PackedVector2Array = horde._pos.slice(0, horde._count)
		for turn: int in roundi(LEAN_SECONDS / STILL_SECONDS):
			for frame: int in roundi(STILL_SECONDS / STEP):
				horde._process(STEP)
			for i: int in horde._count:
				if horde._pos[i].distance_to(before[i]) < STILL and not _has_reached(horde, i) and not _is_in_queue(horde, i):
					still += 1
					where.append("%s verso %s" % [horde._pos[i], bank])
			before = horde._pos.slice(0, horde._count)
	test._check("col domatore appoggiato alle rive la strada è pronta entro un secondo, e nessuno resta fermo", places > 0
			and ready <= READY_SECONDS and still == 0, "%d rive in caselle chiuse; pronta in %.2f secondi; %d fermi %s" % [
			places, ready, still, ", ".join(where)])


# Il domatore si sposta di colpo (una partita nuova, il ritorno dal duello): la strada di prima
# non vale più, e nessuno la segue allontanandosi da lui.
static func _jump_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var there := Vector2.INF
	for p: Vector2 in _free_points(shape, dice, PLACE_TRIES / 10, false, shape.bounds()):
		if absf(p.distance_to(shape.start) - JUMP) < 1.0:
			there = p
			break
	if not there.is_finite():
		test._check("se il domatore si sposta di colpo nessuno segue la strada di prima", false, "nessun posto a %.0f" % JUMP)
		return
	_send(horde, shape.start, _free_points(shape, dice, JUMP_CROWD, false, Rect2(shape.start, Vector2.ZERO).grow(horde.config.field_reach)), false)
	for frame: int in roundi(READY_SECONDS / STEP):
		horde._process(STEP)
	var was_ready: bool = horde._field != null and horde._field.is_ready()
	horde._tamer_pos = there
	horde._process(STEP)
	var old: int = 0
	for i: int in horde._count:
		old += int(horde._field == null or horde._field.heading(horde._pos[i], false) != Vector2.ZERO)
	var roads := Roads.new(shape, false)
	roads.to(there)
	var away := PackedInt32Array()
	away.resize(horde._count)
	var longest: int = 0
	# Si allontana chi allunga sia la strada sia la linea d'aria: chi fa il giro accorcia la
	# prima, chi è fuori dalla finestra e va dritto la seconda.
	var before := PackedVector2Array()
	for i: int in horde._count:
		before.append(Vector2(roads.from(horde._pos[i]), horde._pos[i].distance_to(there)))
	for frame: int in roundi(READY_SECONDS * 3.0 / STEP):
		horde._process(STEP)
		for i: int in horde._count:
			var left := Vector2(roads.from(horde._pos[i]), horde._pos[i].distance_to(there))
			away[i] = away[i] + 1 if left.x > before[i].x + 0.0001 and left.y > before[i].y + 0.0001 else 0
			longest = maxi(longest, away[i])
			before[i] = left
	test._check("se il domatore si sposta di colpo nessuno segue la strada di prima", was_ready and old == 0
			and longest * STEP <= JUMP_AWAY_SECONDS and horde._field.is_ready(),
			"%d col passo di prima; chi si allontana di più lo fa per %.2f secondi" % [old, longest * STEP])


# Il domatore fermo attorno a un guado, in ogni direzione: da dentro il guado e dalle due rive
# arrivano tutti, giudicati da dove sono davvero. Vanno da soli: non si urtano, così nessuno è
# liberato dagli spintoni di un altro.
static func _round_check(test: CanyonGameTest, shape: MapShape, roads: Roads, which: int) -> void:
	var horde: Horde = test._horde
	var ford: Vector2 = shape.fords[which]
	var separation: float = horde.config.separation_strength
	horde.config.separation_strength = 0.0
	var starts: Array[Vector2] = []
	for away: float in ROUND_STARTS:
		for k: int in DIRECTIONS if away > 0.0 else 1:
			var p: Vector2 = ford + Vector2.from_angle(TAU * k / DIRECTIONS) * away
			if shape.is_free(p, false):
				starts.append(p)
	var goals: int = 0
	var sent: int = 0
	var arrived: int = 0
	var worst: float = 0.0
	var stopped := PackedStringArray()
	for away: float in ROUND_AT:
		for degrees: int in range(0, 360, ROUND_DEGREES):
			var goal: Vector2 = ford + Vector2.from_angle(deg_to_rad(degrees)) * away
			if not shape.is_free(goal, false):
				continue
			goals += 1
			roads.to(goal, ROUND_ROAD)
			_send(horde, goal, starts, false)
			for k: int in ROAD_STEPS:
				horde._advance_field()
			var limits := PackedFloat32Array()
			var longest: float = 0.0
			for i: int in horde._count:
				limits.append(LATE * roads.from(starts[i]) / horde._speed[i])
				longest = maxf(longest, limits[i])
			sent += horde._count
			var there := PackedByteArray()
			there.resize(horde._count)
			var clock: float = 0.0
			while is_finite(longest) and clock <= longest and there.has(0):
				horde._process(STEP)
				clock += STEP
				for i: int in horde._count:
					if there[i] == 0 and clock <= limits[i] and _has_reached(horde, i):
						there[i] = 1
						worst = maxf(worst, clock / limits[i] * LATE)
			arrived += there.count(1)
			if there.has(0):
				var i: int = there.find(0)
				stopped.append("%d° a %.0f: %d (uno in %s)" % [degrees, away, there.count(0), horde._pos[i]])
	horde.config.separation_strength = separation
	test._check("attorno al guado %d, ovunque stia il domatore, arrivano tutti" % (which + 1), goals > 0 and starts.size() > DIRECTIONS
			and arrived == sent, "%d posti, %d su %d, il più lento in %.2f volte la strada più corta; fermi: %s" % [
			goals, arrived, sent, worst, ", ".join(stopped)])


# Lo stesso in folla, dove la strada è più difficile: il domatore fermo dietro una lingua d'acqua più
# sottile di una casella, i nemici sull'altra riva. Chi arriva cade; alla fine non ne resta nessuno.
static func _crowd_check(test: CanyonGameTest, shape: MapShape, which: int) -> void:
	var horde: Horde = test._horde
	var ford: Vector2 = shape.fords[which]
	var places: Dictionary[Vector2, float] = tongues(shape, ford, ROUND_AT[-1])
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	var left := PackedStringArray()
	var slowest: float = 0.0
	for goal: Vector2 in places:
		var starts: Array[Vector2] = []
		for _try: int in PLACE_TRIES:
			var p: Vector2 = ford + Vector2.from_angle(dice.randf_range(0.0, TAU)) * sqrt(dice.randf()) * ROUND_AT[-1]
			if shape.is_free(p, false) and _stream_between(shape, p, goal) % 2 == 1:
				starts.append(p)
			if starts.size() == JAM:
				break
		_send(horde, goal, starts, false)
		for k: int in ROAD_STEPS:
			horde._advance_field()
		var clock: float = 0.0
		while clock < JAM_SECONDS and horde._count > 0:
			horde._process(STEP)
			clock += STEP
			for i: int in horde._count:
				if horde._hp[i] > 0.0 and _has_reached(horde, i):
					horde._hp[i] = 0.0
					horde._dead_pending += 1
		slowest = maxf(slowest, clock)
		if horde._count > 0:
			left.append("%d verso %s (uno in %s)" % [horde._count, goal, horde._pos[0]])
	test._check("al guado %d una folla dietro una lingua d'acqua passa tutta" % (which + 1), not places.is_empty() and left.is_empty(),
			"%d posti del domatore, %d nemici ogni volta, l'ultimo dopo %.0f secondi; restano: %s" % [places.size(), JAM, slowest, ", ".join(left)])


## I posti attorno a un guado, a tanta distanza, da cui la linea verso il suo centro passa meno di
## una casella delle strade di acqua o roccia; e quanta.
static func tongues(shape: MapShape, ford: Vector2, away: float) -> Dictionary[Vector2, float]:
	var places: Dictionary[Vector2, float] = {}
	for degrees: int in range(0, 360, ROUND_DEGREES):
		var place: Vector2 = ford + Vector2.from_angle(deg_to_rad(degrees)) * away
		if not shape.is_free(place, false):
			continue
		var shut: float = 0.0
		for k: int in roundi(away / AGAINST):
			shut += AGAINST * int(not shape.is_free(ford.move_toward(place, k * AGAINST), false))
		if shut > 0.0 and shut < shape.route_cell():
			places[place] = shut
	return places


# Tutti sull'altra riva, domatore oltre il guado: passano, e la fila non si ferma mai. Chi
# arriva dal domatore cade: se no la folla attorno a lui, fermo, si allunga in un cuneo fino al
# guado e ne tiene fuori un terzo, e fa lo stesso in campo aperto, senza nessun guado.
static func _queue_check(test: CanyonGameTest, shape: MapShape, which: int) -> void:
	var horde: Horde = test._horde
	var ford: Vector2 = shape.fords[which]
	var across: Vector2 = _across_stream(shape, ford)
	var tamer: Vector2 = shape.nearest_free(ford + across * QUEUE_TAMER, false)
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	var starts: Array[Vector2] = []
	var reach: float = sqrt(QUEUE * 2.0 / PI)
	for k: int in PLACE_TRIES:
		var p: Vector2 = ford - across.rotated(dice.randf_range(-PI, PI) * 0.5) * (reach * sqrt(dice.randf()) + QUEUE_NEAR * 0.5)
		if starts.size() < QUEUE and shape.is_free(p, false) and _stream_between(shape, p, tamer) % 2 == 1:
			starts.append(p)
	_send(horde, tamer, starts, false)
	var passed: int = 0
	var fallen: int = 0
	var stuck: int = 0
	var full: float = INF
	var steps := PackedStringArray()
	for second: int in roundi(QUEUE_SECONDS):
		for frame: int in roundi(1.0 / STEP):
			horde._process(STEP)
			for i: int in horde._count:
				if horde._hp[i] > 0.0 and _has_reached(horde, i):
					horde._hp[i] = 0.0
					horde._dead_pending += 1
					fallen += 1
		var now: int = fallen
		var queued: int = 0
		for i: int in horde._count:
			if horde._hp[i] <= 0.0:
				continue
			var here: bool = _stream_between(shape, horde._pos[i], tamer) % 2 == 0
			now += int(here)
			queued += int(not here and horde._pos[i].distance_to(ford) < QUEUE_NEAR)
		stuck += int(passed > 0 and now <= passed and queued > 0)
		passed = now
		steps.append(str(now))
		if now >= QUEUE * QUEUE_PASSED and full == INF:
			full = second + 1.0
	test._check("la fila al guado %d passa, e non si ferma" % (which + 1), starts.size() == QUEUE and full <= QUEUE_SECONDS and stuck == 0,
			"%d mandati, nove su dieci in %.0f secondi, %d secondi fermi; passati: %s" % [starts.size(), full, stuck, " ".join(steps)])


# Un mucchio di nemici nello stesso punto, accanto alla parete bassa e al torrente: la folla li
# lancia lontano, ma nessuno finisce dall'altra parte.
static func _pile_checks(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var places: Array[Push] = _crossings(shape)
	var banks: int = places.size()
	places.append_array(_walls(shape))
	for step: float in PILES:
		var beyond: int = 0
		var wrong: int = 0
		var longest: float = 0.0
		for push: Push in places:
			var edge: Vector2 = shape.reached(push.from, push.target, false)
			var pile: Array[Vector2] = []
			pile.resize(PILES[step])
			pile.fill(edge)
			_send(horde, push.from + (push.from - edge), pile, false)
			for frame: int in roundi(PILE_SECONDS / step):
				horde._process(step)
				for i: int in horde._count:
					longest = maxf(longest, horde._push[i].length() * minf(horde.config.separation_strength * step, 1.0))
				wrong += _not_free(horde, shape, false)
			for i: int in horde._count:
				beyond += int(_is_beyond(shape, edge, horde._pos[i]))
		test._check("un mucchio accanto a un ostacolo non lancia nessuno dall'altra parte, a %d fotogrammi" % roundi(1.0 / step),
				banks > 0 and places.size() > banks and longest > shape.sure_step() and beyond == 0 and wrong == 0,
				"%d rive e %d pareti, la spinta più lunga %.1f; %d oltre, %d volte dentro" % [banks, places.size() - banks, longest, beyond, wrong])
	# Chi fluttua, lanciato verso l'acqua, ci resta sopra: anche una spinta lunga si giudica col suo genere.
	var step: float = PILES.keys()[0]
	var thrown: int = 0
	var held: int = 0
	for k: int in banks:
		var edge: Vector2 = shape.reached(places[k].from, places[k].target, false)
		var pile: Array[Vector2] = []
		pile.resize(PILES[step])
		pile.fill(edge)
		_send(horde, places[k].from + (places[k].from - edge), pile, true)
		horde._process(step)
		for i: int in horde._count:
			var push: Vector2 = horde._push[i] * minf(horde.config.separation_strength * step, 1.0)
			# (nello stesso fotogramma fa anche un passo verso il domatore)
			if push.length() > shape.sure_step() and not shape.is_free(edge + push.limit_length(shape.cell), false):
				thrown += 1
				held += int(shape.is_free(horde._pos[i], false))
	test._check("e chi fluttua, lanciato verso l'acqua, ci resta sopra", thrown > 0 and held == 0,
			"%d lanciati lontano, %d tirati a riva" % [thrown, held])


# --- I casi a parte -----------------------------------------------------------------

# Un blocco della Fusione dietro ogni ostacolo: ci gira attorno tutto insieme, senza che nessuno
# dei suoi stia mai dove non può o salti da una parte all'altra.
static func _block_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var roads := Roads.new(shape, false)
	var sent: int = 0
	var wrong: int = 0
	var stride: float = 0.0
	var strays: int = 0
	var slowest: float = 0.0
	var stopped := PackedStringArray()
	for push: Push in _opposites(shape):
		roads.to(push.target)
		_send(horde, push.target, _block_places(shape, push.from), false)
		for k: int in ROAD_STEPS:
			horde._advance_field()
		_fuse(horde, BLOCK)
		sent += 1
		horde._process(STEP)
		var group: Array = horde._fuse_groups.values()[0]
		var pace: float = group[2] * STEP
		var wide: float = _block_width(horde, group[0])
		var limit: float = LATE * roads.from(push.from) / (group[2] as float)
		var clock: float = 0.0
		var arrived: bool = false
		while clock < limit and not arrived:
			var before: PackedVector2Array = horde._pos.slice(0, horde._count)
			horde._process(STEP)
			clock += STEP
			for i: int in horde._count:
				wrong += int(not shape.is_free(horde._pos[i], false))
				stride = maxf(stride, before[i].distance_to(horde._pos[i]) / (horde._speed[i] * STEP + pace))
				arrived = arrived or _has_reached(horde, i)
			var away: int = 0
			for i: int in horde._count:
				away += int(horde._pos[i].distance_to(group[0]) > wide + BLOCK_LOOSE)
			strays = maxi(strays, away)
		slowest = maxf(slowest, clock / limit * LATE)
		horde._fuse_groups.clear()
		if not arrived:
			stopped.append("%s verso %s" % [(group[0] as Vector2).round(), push.target.round()])
	test._check("un blocco della Fusione gira attorno a ogni ostacolo, tutto insieme", sent > 1 and stopped.is_empty() and wrong == 0
			and stride <= BLOCK_STRIDE and strays <= BLOCK_STRAYS,
			"%d blocchi da %d, il più lento in %.2f volte la strada più corta; %d volte dentro, il passo più lungo %.1f volte il suo, al massimo %d fuori dal blocco; fermi: %s" % [
			sent, BLOCK, slowest, wrong, stride, strays, ", ".join(stopped)])


# Quanto costa il giro dell'orda mentre un blocco striscia lungo la parete: contro lo stesso giro,
# con gli stessi nemici, senza blocco. A riprese alternate, così una macchina carica pesa su tutti
# e due.
static func _block_cost_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var wall: Push = _walls(shape)[0]
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	var starts: Array[Vector2] = _block_places(shape, wall.from.move_toward(wall.target, RUN_UP))
	starts.append_array(_free_points(shape, dice, BLOCK_CROWD - BLOCK, false, Rect2(wall.target, Vector2.ZERO).grow(sqrt(BLOCK_CROWD))))
	var times: Array[PackedFloat64Array] = [PackedFloat64Array(), PackedFloat64Array()]
	for take: int in BLOCK_TAKES:
		for fused: int in 2:
			_send(horde, wall.target, starts, false)
			for k: int in ROAD_STEPS if take == 0 and fused == 0 else 0:
				horde._advance_field()
			if fused == 1:
				_fuse(horde, BLOCK)
			for frame: int in BLOCK_FRAMES:
				var began: int = Time.get_ticks_usec()
				horde._update_enemies(STEP)
				times[fused].append((Time.get_ticks_usec() - began) / 1000.0)
			horde._fuse_groups.clear()
	for list: PackedFloat64Array in times:
		list.sort()
	var usual: float = times[0][times[0].size() / 2]
	var with_block: float = times[1][times[1].size() / 2]
	test._check("e il giro dell'orda non costa più del doppio", starts.size() == BLOCK_CROWD and with_block <= usual * BLOCK_COST,
			"%.2f ms col blocco contro la parete, %.2f senza, con %d nemici" % [with_block, usual, starts.size()])
	test._empty_horde()


# Un blocco che striscia lungo la parete: chi non è al suo posto chiede se vede il centro una volta
# ogni HordeField.REMEMBERED fotogrammi, più una quando il centro cambia casella delle strade.
static func _block_sight_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var sighted: Sighted = Sighted.of(shape)
	horde.map_shape = sighted
	var wall: Push = _walls(shape)[0]
	_send(horde, wall.target, _block_places(shape, wall.from.move_toward(wall.target, RUN_UP)), false)
	for k: int in ROAD_STEPS:
		horde._advance_field()
	_fuse(horde, BLOCK)
	horde._process(STEP)
	sighted.group = horde._fuse_groups.values()[0]
	var crossed: int = 0
	var away: int = 0
	for frame: int in BLOCK_SIGHT_FRAMES:
		var cell: int = shape.route_index(sighted.group[0])
		horde._process(STEP)
		crossed += int(shape.route_index(sighted.group[0]) != cell)
		for i: int in horde._count:
			away += int(horde._pos[i].distance_to((sighted.group[0] as Vector2) + horde._fuse_offset[i]) > horde._speed[i] * STEP)
	horde._fuse_groups.clear()
	horde.map_shape = shape
	var most: int = BLOCK * (ceili(float(BLOCK_SIGHT_FRAMES) / HordeField.REMEMBERED) + crossed + 1)
	test._check("e chi è in un blocco non chiede a ogni fotogramma se vede il centro", sighted.looks > 0 and away > most and sighted.looks <= most,
			"%d domande in %d fotogrammi, al più %d; fuori posto %d volte, il centro ha cambiato casella %d volte" % [
			sighted.looks, BLOCK_SIGHT_FRAMES, most, away, crossed])
	test._empty_horde()


# Perno, nell'anteprima del Focus: chi è tirato contro un ostacolo ci si ferma, come farà davvero.
static func _forecast_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: HordeLinks = test._horde
	var off: float = 0.0
	var sent: int = 0
	var stopped: int = 0
	for floats: bool in [false, true]:
		var pushes: Array[Push] = _pushes(shape, floats)
		# Metà partono già appoggiati, e tirati quasi lungo l'ostacolo.
		for k: int in range(0, pushes.size(), 2):
			var edge: Vector2 = shape.reached(pushes[k].from, pushes[k].target, floats)
			var along: Vector2 = pushes[k].from.direction_to(pushes[k].target).orthogonal().rotated(deg_to_rad(k % GRAZE - GRAZE * 0.5))
			pushes[k] = Push.new(edge, edge + along * MARCH_MOST)
		_send(horde, shape.start, _starts_of(pushes), floats)
		sent += horde._count
		for i: int in horde._count:
			horde._knock[i] = horde._pull_to(pushes[i].target, i)
		var from: PackedVector2Array = horde._pos.duplicate()
		var knock: PackedVector2Array = horde._knock.duplicate()
		horde._rehearse_travel(horde.links_config.pull_seconds)
		var told: PackedVector2Array = horde._pos
		horde._pos = from
		horde._knock = knock.duplicate()
		var separation: float = horde.config.separation_strength
		horde.config.separation_strength = 0.0
		var done := PackedByteArray()
		done.resize(horde._count)
		for frame: int in roundi(horde.links_config.pull_seconds / STEP):
			horde._process(STEP)
			for i: int in horde._count:
				if done[i] == 0 and horde._knock[i] == Vector2.ZERO:
					done[i] = 1
					off = maxf(off, horde._pos[i].distance_to(told[i]))
					stopped += int(told[i].distance_to(pushes[i].from + knock[i]) > FORECAST_NEAR)
		sent -= done.count(1)
		horde.config.separation_strength = separation
	test._check("Perno, nell'anteprima, si ferma contro gli ostacoli come davvero", sent == 0 and stopped > DIRECTIONS and off < FORECAST_NEAR,
			"%d non arrivati, %d fermati da un ostacolo, al massimo a %.2f da dove finiscono" % [sent, stopped, off])


# Il gorgo e la Luce esca col centro in una roccia, o in acqua: chi è tirato si ferma lì contro, non
# trema e non finisce dentro un altro. Lo stesso tiro in campo aperto dice quanti ci finiscono di solito.
# Il tremito si guarda in chi il tiro prende: chi non ci sta è tornato a camminare verso il domatore.
static func _drawn_checks(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var pulls: Dictionary[String, Callable] = {
		"Maelstrom": func(active: bool, center: Vector2) -> void:
			horde.on_vortex_changed(active, center, MAELSTROM.radius, MAELSTROM.pull_speed, 0, MAELSTROM),
		"la Luce esca": func(active: bool, center: Vector2) -> void:
			horde.on_lure_changed(0, active, center, LURE_MONSTER.lure_radius, LURE_MONSTER.lure_pull_speed, SETTLE_SECONDS, Color.WHITE),
	}
	var reaches: Dictionary[String, float] = {"Maelstrom": MAELSTROM.radius, "la Luce esca": LURE_MONSTER.lure_radius}
	var spots: Array[Push] = _walls(shape)
	var crossings: Array[Push] = _crossings(shape)
	for k: int in STREAM_PLACES:
		spots.append(crossings[k * crossings.size() / STREAM_PLACES])
	# Per ultimo, il campo aperto.
	var clearing: Vector2 = _clearing(shape)
	spots.append(Push.new(clearing, clearing))
	for who: String in pulls:
		var places: int = 0
		var wrong: int = 0
		var tremble: float = 0.0
		var worst := Vector2.INF
		var against: int = 0
		var piled: int = 0
		var open: int = 0
		for push: Push in spots:
			for floats: bool in [false, true]:
				var center: Vector2 = (push.from + push.target) * 0.5
				var is_clear: bool = push == spots[-1]
				if shape.is_free(center, floats) and not is_clear:
					continue
				var starts: Array[Vector2] = []
				for k: int in DRAWN:
					starts.append(shape.nearest_free(center + Vector2.from_angle(k * 2.4) * MAELSTROM.radius * sqrt((k + 1.0) / DRAWN), floats))
				_send(horde, center + Vector2.RIGHT * TERROR_AWAY * 2.0, starts, floats)
				pulls[who].call(true, center)
				for frame: int in roundi((SETTLE_SECONDS + 1.0) / STEP):
					var before: PackedVector2Array = horde._pos.slice(0, horde._count)
					horde._process(STEP)
					wrong += _not_free(horde, shape, floats)
					for i: int in horde._count if frame * STEP >= SETTLE_SECONDS and not is_clear else 0:
						var moved: float = before[i].distance_to(horde._pos[i])
						if moved > tremble and maxf(before[i].distance_to(center), horde._pos[i].distance_to(center)) <= reaches[who]:
							tremble = moved
							worst = horde._pos[i]
				pulls[who].call(false, center)
				if is_clear:
					open = maxi(open, _piled(horde))
					continue
				places += 1
				piled += _piled(horde)
				for i: int in horde._count:
					against += int(not shape.is_free(horde._pos[i].move_toward(center, AGAINST), floats))
		test._check("tirati verso una roccia o l'acqua, ci si ferma contro senza tremare: %s" % who, places > 1 and wrong == 0
				and against > places and tremble < TREMBLE,
				"%d posti, %d appoggiati, %d volte dentro; chi è fermo si muove di %.3f a fotogramma, in %s" % [places, against, wrong, tremble, worst])
		test._check("e senza ammucchiarsi più che in campo aperto: %s" % who, places > 1 and clearing.is_finite()
				and piled <= places * (open + DRAWN * PILED_MORE),
				"%.2f coppie una dentro l'altra per posto, su %d nemici; in campo aperto %d" % [float(piled) / places, DRAWN, open])


# Un tiro in campo aperto raduna i suoi allo stesso modo con e senza un altro tiro, lontano, contro una
# roccia o l'acqua: ognuno dei tre generi (gorgo, Luce esca, tempesta di sabbia) con ognuno.
static func _two_pulls_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var clearing: Vector2 = _clearing(shape)
	var reaches: Array[float] = [MAELSTROM.radius, LURE_MONSTER.lure_radius, SANDSTORM.storm_radius]
	var names: PackedStringArray = ["Maelstrom", "Luce esca", "tempesta"]
	var spots: Array[Vector2] = []
	for push: Push in _walls(shape) + _crossings(shape):
		var middle: Vector2 = (push.from + push.target) * 0.5
		if middle.distance_to(clearing) > TWO_APART and spots.size() < STREAM_PLACES:
			spots.append(middle)
	var pairs: int = 0
	var against: int = 0
	var off: float = 0.0
	var spread := PackedStringArray()
	for open: int in 3:
		var near: Array[float] = [0.0, 0.0]
		for other: int in 3:
			for spot: Vector2 in spots:
				pairs += 1
				var starts: Array[Vector2] = []
				for center: Vector2 in [clearing, spot]:
					for k: int in DRAWN:
						starts.append(shape.nearest_free(center + Vector2.from_angle(k * 2.4) * MAELSTROM.radius * sqrt((k + 1.0) / DRAWN), false))
				var alone := PackedVector2Array()
				for both: bool in [false, true]:
					seed(DRAWN)
					_send(horde, clearing - clearing.direction_to(spot) * TERROR_AWAY * 2.0, starts, false)
					if not both:
						for i: int in range(DRAWN, horde._count):
							horde._pin_left[i] = INF
					_pull(horde, open, clearing, other, spot if both else Vector2.INF)
					for frame: int in roundi(MAELSTROM.duration / STEP):
						horde._process(STEP)
					_pull(horde, open, Vector2.INF, other, Vector2.INF)
					for i: int in DRAWN:
						near[int(both)] += horde._pos[i].distance_to(clearing)
						if both:
							off = maxf(off, alone[i].distance_to(horde._pos[i]))
					for i: int in range(DRAWN, horde._count) if both else []:
						against += int(horde._pos[i].distance_to(spot) < reaches[other]
								and not shape.is_free(horde._pos[i].move_toward(spot, AGAINST), false))
					alone = horde._pos.slice(0, DRAWN)
		var many: int = 3 * spots.size() * DRAWN
		spread.append("%s %.2f e %.2f" % [names[open], near[0] / many, near[1] / many])
	test._check("un tiro in campo aperto non sa niente di un altro contro un ostacolo", spots.size() > 1 and against > pairs and off <= SAME_PLACE,
			"%d coppie di tiri, %d appoggiati nel secondo; quanto distano in media dal centro, da solo e in due: %s; il più spostato di %.3f" % [
			pairs, against, ", ".join(spread), off])


# Una barriera alzata addosso ai nemici, con una roccia o l'acqua lì dietro: chi ne è cacciato fuori
# resta dove si può stare, e dalla sua parte.
static func _barrier_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var sent: int = 0
	var wrong: int = 0
	var beyond: int = 0
	var pushed: int = 0
	for push: Push in _walls(shape) + _crossings(shape):
		for ring: bool in [false, true]:
			var edge: Vector2 = shape.reached(push.from, push.target, false)
			var out: Vector2 = push.target.direction_to(push.from)
			var bar := BarrierInfo.new()
			bar.id = 1
			bar.ring = ring
			bar.thickness = RAMPART.barrier_thickness
			bar.direction = out.orthogonal()
			bar.half_length = RUN_UP
			bar.radius = RUN_UP
			# La fila sta fra la barriera e l'ostacolo, già dentro la barriera.
			var touch: float = bar.thickness * 0.5 + (RUN_UP if ring else 0.0)
			bar.center = edge + out * (touch + AGAINST)
			var starts: Array[Vector2] = []
			for k: int in range(-2, 3):
				starts.append(shape.nearest_free(edge + out * AGAINST + bar.direction * k * 0.8, false))
			_send(horde, push.from + out * TERROR_AWAY, starts, false)
			horde.on_barriers_changed([bar] as Array[BarrierInfo])
			sent += horde._count
			for frame: int in roundi(FLIGHT_SECONDS / STEP):
				horde._process(STEP)
				wrong += _not_free(horde, shape, false)
				pushed += int(horde._knock[2] != Vector2.ZERO)
			for i: int in horde._count:
				beyond += int(_is_beyond(shape, edge, horde._pos[i]))
			horde.on_barriers_changed([] as Array[BarrierInfo])
	test._check("cacciato da una barriera contro un ostacolo, nessuno ci finisce dentro o oltre", sent > 1 and pushed > 0 and wrong == 0 and beyond == 0,
			"%d nemici, %d spinte; %d volte dentro, %d oltre" % [sent, pushed, wrong, beyond])


# Terrorizzati, col domatore alle spalle: vanno dritti e si fermano contro acqua e roccia. Fermi:
# né di lato lungo la riva, né avanti e indietro.
static func _terror_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var sent: int = 0
	var wrong: int = 0
	var off: float = 0.0
	var moved: float = 0.0
	var away: int = 0
	for floats: bool in [false, true]:
		for push: Push in _pushes(shape, floats, TERROR_TIMES):
			var ahead: Vector2 = push.from.direction_to(push.target)
			var wall: Vector2 = shape.reached(push.from, push.target, floats)
			# Il domatore di sbieco: la riva è quasi sempre storta rispetto alla fuga.
			var tamer: Vector2 = push.from - ahead.rotated(PI / DIRECTIONS) * TERROR_AWAY
			var end: Vector2 = shape.reached(push.from, push.from + tamer.direction_to(push.from) * MARCH_MOST, floats)
			if end == push.from + tamer.direction_to(push.from) * MARCH_MOST or wall.distance_to(push.from) > MARCH_MOST:
				continue
			_send(horde, tamer, [push.from], floats)
			horde._status[0] |= Horde.STATUS_TERROR
			horde._terror_left[0] = INF
			sent += 1
			var frames: int = roundi((MARCH_MOST / (horde._speed[0] * horde._terror_speed) + 1.0) / STEP)
			for frame: int in frames:
				var before: Vector2 = horde._pos[0]
				horde._process(STEP)
				wrong += int(not shape.is_free(horde._pos[0], floats))
				if frame > frames - roundi(1.0 / STEP):
					moved = maxf(moved, before.distance_to(horde._pos[0]))
			off = maxf(off, horde._pos[0].distance_to(end))
			away += int(horde._pos[0].distance_to(tamer) > push.from.distance_to(tamer))
	test._check("terrorizzati scappano dritti, e si fermano contro acqua e roccia", sent > DIRECTIONS and wrong == 0 and off < AGAINST * 2.0
			and moved <= TERROR_STILL and away == sent,
			"%d in fuga, %d volte dentro, al massimo a %.2f da dove l'ostacolo li ferma; poi si muovono di %.4f a fotogramma" % [sent, wrong, off, moved])
	# In folla: chi è contro l'ostacolo non trema per gli spintoni di chi arriva dopo.
	var pressed: int = 0
	var piled: int = 0
	wrong = 0
	moved = 0.0
	for push: Push in _walls(shape):
		var back: Vector2 = push.target.direction_to(push.from)
		var starts: Array[Vector2] = []
		for k: int in DRAWN:
			starts.append(shape.nearest_free(push.from + back * RUN_UP + Vector2.from_angle(k * 2.4) * RUN_UP * 2.0 * sqrt((k + 1.0) / DRAWN), false))
		_send(horde, push.from + back * TERROR_AWAY * 2.0, starts, false)
		for i: int in horde._count:
			horde._status[i] |= Horde.STATUS_TERROR
			horde._terror_left[i] = INF
		for frame: int in roundi((SETTLE_SECONDS * 2.0) / STEP):
			var before: PackedVector2Array = horde._pos.slice(0, horde._count)
			horde._process(STEP)
			wrong += _not_free(horde, shape, false)
			for i: int in horde._count if frame * STEP >= SETTLE_SECONDS * 2.0 - 1.0 else 0:
				var p: Vector2 = horde._pos[i]
				if not shape.is_free(p + horde._tamer_pos.direction_to(p) * AGAINST, false):
					pressed += 1
					moved = maxf(moved, before[i].distance_to(p))
		piled += _piled(horde)
	test._check("e in folla, chi è contro l'ostacolo non trema", pressed > DRAWN and wrong == 0 and moved < TREMBLE,
			"%d fuggitivi per roccia, %d volte dentro; chi è appoggiato si muove al massimo di %.3f a fotogramma; %.1f coppie una dentro l'altra per posto" % [
			DRAWN, wrong, moved, float(piled) / _walls(shape).size()])
	test._empty_horde()


# --- Aiuti ------------------------------------------------------------------------

# I posti di un blocco attorno a un punto, in cerchio, tutti dove si può stare.
static func _block_places(shape: MapShape, center: Vector2) -> Array[Vector2]:
	var places: Array[Vector2] = []
	for k: int in BLOCK:
		places.append(shape.nearest_free(center + Vector2.from_angle(k * 2.4) * RUN_UP * sqrt((k + 0.5) / BLOCK), false))
	return places


# Salda i primi nemici in un blocco solo, che non si scioglie.
static func _fuse(horde: Horde, count: int) -> void:
	horde._m33a_reaction_started()
	for reaction: ReactionData in horde._reactions:
		if reaction.fuse_seconds > 0.0:
			for i: int in count:
				horde._m33a_apply_to(i, reaction)
	horde._fuse_groups[horde._fuse_current][1] = INF


# Accende due tiri, ognuno di un genere (0 gorgo, 1 Luce esca, 2 tempesta di sabbia), dai segnali
# veri; con un centro infinito lo spegne.
static func _pull(horde: Horde, first: int, first_at: Vector2, second: int, second_at: Vector2) -> void:
	var storms := PackedVector2Array()
	for which: int in 2:
		var at: Vector2 = [first_at, second_at][which]
		match [first, second][which]:
			0:
				horde.on_vortex_changed(at.is_finite(), at, MAELSTROM.radius, MAELSTROM.pull_speed, which, MAELSTROM)
			1:
				horde.on_lure_changed(which, at.is_finite(), at, LURE_MONSTER.lure_radius, LURE_MONSTER.lure_pull_speed, SETTLE_SECONDS, Color.WHITE)
			2 when at.is_finite():
				storms.append(at)
	var radii := PackedFloat32Array()
	var speeds := PackedFloat32Array()
	for storm: Vector2 in storms:
		radii.append(SANDSTORM.storm_radius)
		speeds.append(SANDSTORM.storm_pull_speed)
	horde.on_sandstorms_changed(storms, radii, speeds)


# Un posto da cui per un bel pezzo, in ogni verso, non c'è niente.
static func _clearing(shape: MapShape) -> Vector2:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for p: Vector2 in _free_points(shape, dice, ROAD_POINTS, false, shape.bounds()):
		var is_clear: bool = true
		for k: int in DIRECTIONS * 2:
			var end: Vector2 = p + Vector2.from_angle(TAU * k / (DIRECTIONS * 2)) * TERROR_AWAY * 2.0
			is_clear = is_clear and shape.reached(p, end, false) == end
		if is_clear:
			return p
	return Vector2.INF


# Quante coppie di nemici sono una dentro l'altra.
static func _piled(horde: Horde) -> int:
	var count: int = 0
	for i: int in horde._count:
		for j: int in i:
			count += int(horde._pos[i].distance_to(horde._pos[j]) < (horde._radius[i] + horde._radius[j]) * PILED)
	return count


# Quanto dista dal centro del blocco il suo più lontano.
static func _block_width(horde: Horde, center: Vector2) -> float:
	var widest: float = 0.0
	for i: int in horde._count:
		if horde._fuse_group[i] != -1:
			widest = maxf(widest, horde._pos[i].distance_to(center))
	return widest


static func _starts_of(pushes: Array[Push]) -> Array[Vector2]:
	var starts: Array[Vector2] = []
	for push: Push in pushes:
		starts.append(push.from)
	return starts


# Le spinte contro ogni ostacolo che ferma quel genere: al più `most` per posto.
static func _pushes(shape: MapShape, floats: bool, most: int = DIRECTIONS) -> Array[Push]:
	var pushes: Array[Push] = []
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.BORDER or (floats and obstacle.kind == MapObstacle.Kind.WATER):
			continue
		var since: float = INF
		for i: int in obstacle.points.size() - 1:
			var middle: Vector2 = (obstacle.points[i] + obstacle.points[i + 1]) * 0.5
			since += obstacle.points[i].distance_to(obstacle.points[i + 1])
			if since >= PLACE_GAP and not shape.is_free(middle, floats) and shape.nearest_inside(middle) == middle:
				since = 0.0
				pushes.append_array(_around(shape, middle, floats, most))
	pushes.append_array(_border_pushes(shape, floats, most))
	return pushes


# Contro il bordo: un punto oltre la linea ogni tanto.
static func _border_pushes(shape: MapShape, floats: bool, most: int) -> Array[Push]:
	var pushes: Array[Push] = []
	var line: PackedVector2Array = shape.stop_line()
	var since: float = INF
	for i: int in line.size() - 1:
		since += line[i].distance_to(line[i + 1])
		if since < PLACE_GAP:
			continue
		since = 0.0
		var side: Vector2 = line[i].direction_to(line[i + 1]).orthogonal() * OUTWARD
		var middle: Vector2 = (line[i] + line[i + 1]) * 0.5
		var out: Vector2 = middle + side
		if shape.nearest_inside(out) == out:
			out = middle - side
		pushes.append_array(_around(shape, out, floats, most))
	return pushes


# Attorno a un punto vietato, verso per verso: da RUN_UP unità oltre il limite, se lì è libero.
static func _around(shape: MapShape, target: Vector2, floats: bool, most: int) -> Array[Push]:
	var pushes: Array[Push] = []
	for k: int in DIRECTIONS:
		var way: Vector2 = Vector2.from_angle(TAU * k / DIRECTIONS)
		var out: float = MARCH
		while out < MARCH_MOST and not shape.is_free(target + way * out, floats):
			out += MARCH
		var limit: Vector2 = target + way * out
		var from: Vector2 = limit + way * RUN_UP
		if out < MARCH_MOST and shape.is_free(limit, floats) and shape.reached(limit, from, floats) == from:
			pushes.append(Push.new(from, target))
			if pushes.size() == most:
				break
	return pushes


# Da una riva all'altra del torrente, dritti, lontano dai guadi e dal bordo.
static func _crossings(shape: MapShape) -> Array[Push]:
	var pushes: Array[Push] = []
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.WATER:
			continue
		var reach: float = obstacle.radius + shape.water_room
		for i: int in obstacle.points.size() - 1:
			var at: Vector2 = (obstacle.points[i] + obstacle.points[i + 1]) * 0.5
			var away: float = MapShape.nearest_on(at, shape.stop_line()).distance_to(at)
			for ford: Vector2 in shape.fords:
				away = minf(away, ford.distance_to(at))
			if away < BANK_ROOM or shape.nearest_inside(at) != at:
				continue
			var across: Vector2 = obstacle.points[i].direction_to(obstacle.points[i + 1]).orthogonal()
			var push := Push.new(at + across * (reach + RUN_UP), at - across * (reach + FAR_SIDE))
			if shape.is_free(push.from, false) and shape.is_free(push.target, false):
				pushes.append(push)
	return pushes


# Punti in mezzo al torrente, fermi lì.
static func _afloat(shape: MapShape) -> Array[Push]:
	var pushes: Array[Push] = []
	for push: Push in _crossings(shape):
		var middle: Vector2 = (push.from + push.target) * 0.5
		pushes.append(Push.new(middle, middle))
	return pushes


# Quante volte un tratto passa la mezzeria del torrente: dispari = le due rive.
static func _stream_between(shape: MapShape, from: Vector2, to: Vector2) -> int:
	var count: int = 0
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.WATER:
			continue
		for i: int in obstacle.points.size() - 1:
			count += int(Geometry2D.segment_intersects_segment(from, to, obstacle.points[i], obstacle.points[i + 1]) != null)
	return count


# La prima specie comune che fluttua, o che cammina.
static func _kind(horde: Horde, floats: bool) -> int:
	for kind: int in horde.enemy_types.size():
		if horde._kind_is_elite[kind] == 0 and horde._kind_floats[kind] == int(floats):
			return kind
	return -1


# Un nemico per spinta, che non cade e non fa male, con la sua meta.
static func _place(horde: Horde, pushes: Array[Push], floats: bool) -> void:
	horde._guided.resize(horde.config.capacity)
	horde._guided.fill(1)
	horde._guides.resize(horde.config.capacity)
	horde._count = 0
	horde.spawn(pushes.size(), _kind(horde, floats))
	for i: int in horde._count:
		horde._pos[i] = pushes[i].from
		horde._guides[i] = pushes[i].target
		horde._hp[i] = TOUGH
		horde._attack_damage[i] = 0.0


# Quanti nemici stanno in un punto vietato per quel genere.
static func _not_free(horde: Horde, shape: MapShape, floats: bool) -> int:
	var count: int = 0
	for i: int in horde._count:
		count += int(not shape.is_free(horde._pos[i], floats))
	return count


# Fa cercare tutta la strada fino a `goal`, una fetta dopo l'altra.
static func _wait_road(field: HordeField, goal: Vector2) -> void:
	for k: int in ROAD_STEPS:
		field.advance(goal)
	# Finita, col domatore fermo, non si rifà.


# Punti a caso in cui si può stare, dentro un riquadro.
static func _free_points(shape: MapShape, dice: RandomNumberGenerator, wanted: int, floats: bool, box: Rect2) -> Array[Vector2]:
	var points: Array[Vector2] = []
	for k: int in PLACE_TRIES:
		if points.size() == wanted:
			break
		var p := Vector2(dice.randf_range(box.position.x, box.end.x), dice.randf_range(box.position.y, box.end.y))
		if shape.is_free(p, floats):
			points.append(p)
	return points


# Attorno a un punto, abbastanza larghi da non urtarsi.
static func _around_point(shape: MapShape, center: Vector2, wanted: int, floats: bool) -> Array[Vector2]:
	var points: Array[Vector2] = []
	for k: int in wanted:
		var p: Vector2 = center + Vector2.from_angle(TAU * k / wanted) * RUN_UP
		if shape.is_free(p, floats) and shape.reached(center, p, floats) == p:
			points.append(p)
	return points


# Nemici che non cadono e non fanno male, col domatore in un posto, e nessuna meta loro.
static func _send(horde: Horde, tamer: Vector2, starts: Array[Vector2], floats: bool) -> void:
	horde._tamer_pos = tamer
	horde._count = 0
	horde.spawn(starts.size(), _kind(horde, floats))
	for i: int in horde._count:
		horde._pos[i] = starts[i]
		horde._hp[i] = TOUGH
		horde._attack_damage[i] = 0.0


# Vero se ne tocca un altro che sta più vicino al domatore: aspetta il suo turno.
static func _is_in_queue(horde: Horde, i: int) -> bool:
	for j: int in horde._count:
		if j != i and horde._pos[j].distance_to(horde._tamer_pos) < horde._pos[i].distance_to(horde._tamer_pos) \
				and horde._pos[j].distance_to(horde._pos[i]) < horde._radius[i] + horde._radius[j] + AGAINST:
			return true
	return false


static func _has_reached(horde: Horde, i: int) -> bool:
	return horde._pos[i].distance_to(horde._tamer_pos) <= horde._radius[i] + horde.tamer_data.radius + REACHED


# Per ogni roccia, e per il torrente ogni tanto, i due lati: nemici da una parte, domatore
# dall'altra, e poi al contrario.
static func _opposites(shape: MapShape) -> Array[Push]:
	var crossings: Array[Push] = _crossings(shape)
	var pairs: Array[Push] = _walls(shape)
	for k: int in mini(crossings.size(), STREAM_PLACES):
		pairs.append(crossings[k * crossings.size() / STREAM_PLACES])
	var both: Array[Push] = []
	for pair: Push in pairs:
		both.append(pair)
		both.append(Push.new(pair.target, pair.from))
	return both


# Di qua e di là dal tratto di mezzo di ogni roccia.
static func _walls(shape: MapShape) -> Array[Push]:
	var pushes: Array[Push] = []
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.ROCK or obstacle.points.size() < 2:
			continue
		var i: int = (obstacle.points.size() - 1) / 2
		var at: Vector2 = (obstacle.points[i] + obstacle.points[i + 1]) * 0.5
		var side: Vector2 = obstacle.points[i].direction_to(obstacle.points[i + 1]).orthogonal() * (obstacle.radius + shape.rock_room + RUN_UP)
		if shape.is_free(at + side, false) and shape.is_free(at - side, false):
			pushes.append(Push.new(at + side, at - side))
	return pushes


# Il verso che attraversa il torrente in un guado, dalla parte della partenza.
static func _across_stream(shape: MapShape, ford: Vector2) -> Vector2:
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind != MapObstacle.Kind.WATER:
			continue
		var nearest: int = 0
		for i: int in obstacle.points.size() - 1:
			if Geometry2D.get_closest_point_to_segment(ford, obstacle.points[i], obstacle.points[i + 1]).distance_to(ford) \
					< Geometry2D.get_closest_point_to_segment(ford, obstacle.points[nearest], obstacle.points[nearest + 1]).distance_to(ford):
				nearest = i
		var across: Vector2 = obstacle.points[nearest].direction_to(obstacle.points[nearest + 1]).orthogonal()
		return across if _stream_between(shape, ford + across * QUEUE_NEAR, shape.start) % 2 == 0 else -across
	return Vector2.RIGHT


# Vero se fra due punti c'è in mezzo la mezzeria di un ostacolo, guadi compresi.
static func _is_beyond(shape: MapShape, from: Vector2, to: Vector2) -> bool:
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.BORDER:
			continue
		for i: int in obstacle.points.size() - 1:
			if Geometry2D.segment_intersects_segment(from, to, obstacle.points[i], obstacle.points[i + 1]) != null:
				return true
	return false
