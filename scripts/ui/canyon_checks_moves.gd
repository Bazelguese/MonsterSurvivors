class_name CanyonChecksMoves
extends RefCounted
## Controlli del passo K3a di docs/PIANO_CANYON.md, compito 4: gli scatti si fermano contro
## gli ostacoli, salti e scavi atterrano dove si può stare, e i punti di ogni lancio
## restano nella mappa. Li lancia scripts/ui/canyon_game_test.gd, a partita cominciata.
## Le mosse partono dalla coda vera della squadra, che è l'unica a muoversi; i suoi segnali
## li sente solo questa prova. I posti si cercano sulla mappa, con gli aiuti di
## CanyonChecksSquad.

## Quanti sono: li somma expected() di canyon_game_test.gd.
const CHECKS: int = 26
const MOVES: String = "res://data/moves"
const TEST_MOVES: String = "test"
const MOVE_COUNT: int = 97
const FLASH_STEP: TechniqueData = preload("res://data/moves/metal/bayonet_charge.tres")
const BLAZE_TRAIL: TechniqueData = preload("res://data/moves/fire/blaze_trail.tres")
const FLECHE: TechniqueData = preload("res://data/moves/signatures/fleche.tres")
const RIPOSTE: TechniqueData = preload("res://data/moves/signatures/riposte.tres")
const UNDERMINE: TechniqueData = preload("res://data/moves/signatures/undermine.tres")
const GROUND_POUND: TechniqueData = preload("res://data/moves/earth/ground_pound.tres")
const RAILSHOT: TechniqueData = preload("res://data/moves/metal/railshot.tres")
const SPORE_BURST: TechniqueData = preload("res://data/moves/nature/spore_burst.tres")
const STATIC_PULSE: TechniqueData = preload("res://data/moves/lightning/static_pulse.tres")
const BEAR_TRAP: TechniqueData = preload("res://data/moves/signatures/bear_trap.tres")
const TRIPWIRE: TechniqueData = preload("res://data/moves/metal/tripwire.tres")
const HONEYPOT: TechniqueData = preload("res://data/moves/nature/honeypot.tres")
const SPROUTLINGS: TechniqueData = preload("res://data/moves/nature/sproutlings.tres")
const NEAR: float = 0.01
## Ogni quanto si guarda se una strada passa dove non si può.
const SAMPLE: float = 0.05
## Da quanto prima dell'ostacolo parte uno scatto, e da quanto per la previsione.
const RUN_UP: float = 1.5
const LONG_RUN_UP: float = 5.0
## Quanto si aspetta al massimo la fine di una raffica (secondi), e per quanti fotogrammi
## dopo l'arrivo si guarda che il mostro non salti ancora.
const BURST_LIMIT: float = 5.0
const AFTER_FRAMES: int = 10
## Quanto uno scatto già tagliato può essere ritoccato da chi lo fa partire: niente.
const SAME: float = 0.001
## In quante direzioni si cerca il secondo scatto, e quanto lontano deve restare il punto
## mirato da quello d'arrivo, perché il cerchio della previsione non li prenda tutti e due.
const WAYS: int = 72
const APART: float = 6.0
## Tanti legati da far crescere Valanga fino al suo massimo.
const MANY_LINKED: int = 50


## Un lancio partito, e dov'era il mostro in quel momento.
class Shot:
	var origin: Vector2
	var a: Vector2
	var b: Vector2
	var stood: Vector2
	var target: Vector2  # dove la squadra lo fa correre
	var grown: bool


## Due mosse in coda dello stesso mostro, la seconda uno scatto: cosa si è visto.
class Pairs:
	var tried: int = 0
	var agreed: int = 0  # fine detta, corsa, arrivo e primo ostacolo sono lo stesso punto
	var foreseen: int = 0  # e la previsione mette lì la terza mossa
	var uncut: int = 0  # scatti che nessun ostacolo doveva fermare
	var worst := PackedStringArray()

	func good() -> bool:
		return tried > 0 and agreed == tried and foreseen == tried

	func told() -> String:
		return "%d coppie, %d d'accordo, %d previste, %d mai fermate %s" % [tried, agreed, foreseen, uncut, "; ".join(worst)]


## Com'è andata una raffica: i lanci e dove è arrivato il mostro che si guarda.
class Burst:
	var shots: Array[Shot] = []
	var arrival: Vector2
	var leaps: int = 0  # fotogrammi in salto dopo l'arrivo


static func run(test: CanyonGameTest) -> void:
	await squad_alone(test, _all_checks)


## Fa dei controlli (prova, squadra, forma della mappa) con la squadra che si muove da sola,
## senza nemici, senza colpi legati e senza nessuno che la ascolti; poi rimette tutto a posto.
static func squad_alone(test: CanyonGameTest, checks: Callable) -> void:
	RenderingServer.render_loop_enabled = false
	await test._frames(2)
	var squad: Squad = test._squad
	var shape: MapShape = squad.map_shape
	var modes: Dictionary[Node, Node.ProcessMode] = {}
	for node: Node in test.get_node(^"Main").get_children():
		if node != squad:
			modes[node] = node.process_mode
			node.process_mode = Node.PROCESS_MODE_DISABLED
	test._horde._count = 0
	var before: Array[MonsterData] = squad.monsters.slice(0, 3)
	var links: LinksConfig = squad.links_config
	var linked: int = squad._linked
	squad._linked = 0
	var heard: Array[Dictionary] = _mute(squad)
	# Senza colpi legati i punti sono quelli mirati; li accende chi li prova.
	squad.links_config = null
	await checks.call(test, squad, shape)
	squad.links_config = links
	squad._linked = linked
	for link: Dictionary in heard:
		(link["signal"] as Signal).connect(link["callable"], link["flags"])
	squad.on_threat_updated(false, Vector2.INF, PackedInt32Array([0, 0, 0, 0]), Vector2.INF, Vector2.INF)
	test._horde._count = 0
	for i: int in before.size():
		CanyonChecksSquad._put_line(squad, i, before[i], 0)
	test._put_tamer(shape.start)
	for node: Node in modes:
		node.process_mode = modes[node]
	await test._seconds(0.5)
	RenderingServer.render_loop_enabled = true


static func _all_checks(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	var links: LinksConfig = (test.get_node(^"Main/AimPreview") as AimPreview).links_config
	await _dash_checks(test, squad, shape)
	await _floating_checks(test, squad, shape)
	await _queue_check(test, squad, shape)
	await _landing_checks(test, squad, shape)
	await _riposte_check(test, squad, shape)
	await _laid_check(test, squad, shape)
	await _over_check(test, squad, shape)
	squad.links_config = links
	await _stretched_check(test, squad, shape)
	await _forecast_check(test, squad, shape)
	await _after_leap_checks(test, squad, shape)
	await _after_dash_check(test, squad, shape)
	await _mid_leap_check(test, squad, shape)
	squad.links_config = null
	await _formation_check(test, squad, shape)
	await _rush_checks(test, squad, shape)
	_every_move_check(test)
	_lone_rock_check(test, shape)
	_lone_border_check(test, squad, shape)


# Uno scatto mirato oltre la parete, i massi e il torrente, da chi cammina.
static func _dash_checks(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	var tried: int = 0
	var cut: int = 0
	var stood: int = 0
	var worst := PackedStringArray()
	for move: TechniqueData in [FLASH_STEP, BLAZE_TRAIL] as Array[TechniqueData]:
		_give(squad, 0, "furetto_mascherato", [move])
		for spot: Vector2 in _spots(shape):
			var from: Vector2 = _run_up(shape, spot, RUN_UP, false)
			var goal: Vector2 = from + from.direction_to(spot) * move.attack_range
			var done: Burst = await _launch_from(test, squad, 0, from, [[move, from, goal]])
			if done.shots.size() != 1:
				continue
			tried += 1
			var end: Vector2 = done.shots[0].b
			var good: bool = _stops_at_first(shape, from, goal, end, false)
			cut += int(good)
			var there: bool = done.arrival.distance_to(end) <= Squad.ARRIVE_DISTANCE + NEAR and shape.is_free(done.arrival, false) and done.leaps == 0
			stood += int(there)
			if not good or not there:
				worst.append("%s: %s -> %s, arriva in %s" % [move.display_name, from, end, done.arrival])
	var all: int = _spots(shape).size() * 2
	test._check("uno scatto mirato oltre un ostacolo finisce prima", all > 0 and tried == all and cut == all, "%d su %d %s" % [cut, all, "; ".join(worst)])
	test._check("e il mostro si ferma lì, dove può stare", tried == all and stood == all, "%d su %d" % [stood, all])


# Chi fluttua: sopra l'acqua passa, contro la roccia si ferma.
static func _floating_checks(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	_give(squad, 0, "colibri_vortice", [FLASH_STEP])
	var crossed: int = 0
	var waters: PackedVector2Array = CanyonChecksSquad._water(shape)
	for water: Vector2 in waters:
		var from: Vector2 = _run_up(shape, water, RUN_UP, false)
		var goal: Vector2 = from + from.direction_to(water) * FLASH_STEP.attack_range
		var done: Burst = await _launch_from(test, squad, 0, from, [[FLASH_STEP, from, goal]])
		crossed += int(done.shots.size() == 1 and _blocked_on(shape, from, goal, false) and not _blocked_on(shape, from, goal, true)
				and done.shots[0].b.distance_to(goal) < NEAR and done.arrival.distance_to(goal) <= Squad.ARRIVE_DISTANCE + NEAR and done.leaps == 0)
	test._check("lo scatto di chi fluttua passa l'acqua", not waters.is_empty() and crossed == waters.size(), "%d su %d" % [crossed, waters.size()])
	var stopped: int = 0
	var rocks: PackedVector2Array = CanyonChecksSquad._rocks(shape)
	for rock: Vector2 in rocks:
		var from: Vector2 = _run_up(shape, rock, RUN_UP, true)
		var goal: Vector2 = from + from.direction_to(rock) * FLASH_STEP.attack_range
		var done: Burst = await _launch_from(test, squad, 0, from, [[FLASH_STEP, from, goal]])
		stopped += int(done.shots.size() == 1 and _stops_at_first(shape, from, goal, done.shots[0].b, true)
				and done.arrival.distance_to(done.shots[0].b) <= Squad.ARRIVE_DISTANCE + NEAR)
	test._check("e si ferma contro la roccia", not rocks.is_empty() and stopped == rocks.size(), "%d su %d" % [stopped, rocks.size()])


# Due scatti in coda dello stesso mostro: il secondo parte da dove si è fermato il primo.
static func _queue_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	_give(squad, 0, "furetto_mascherato", [FLASH_STEP, BLAZE_TRAIL])
	var good: int = 0
	var seen := PackedStringArray()
	var spots: PackedVector2Array = _spots(shape)
	for spot: Vector2 in spots:
		var from: Vector2 = _run_up(shape, spot, RUN_UP, false)
		var way: Vector2 = from.direction_to(spot)
		var goal: Vector2 = from + way * FLASH_STEP.attack_range
		var done: Burst = await _launch_from(test, squad, 0, from, [[FLASH_STEP, from, goal], [BLAZE_TRAIL, from, from - way * BLAZE_TRAIL.attack_range]])
		if done.shots.size() != 2:
			continue
		var second: Shot = done.shots[1]
		var right: bool = done.shots[0].b.distance_to(goal) > NEAR and second.origin.distance_to(done.shots[0].b) <= Squad.ARRIVE_DISTANCE + NEAR \
				and shape.is_free(second.origin, false) and second.stood.distance_to(second.origin) < NEAR \
				and done.arrival.distance_to(second.b) <= Squad.ARRIVE_DISTANCE + NEAR and shape.is_free(done.arrival, false)
		good += int(right)
		if not right:
			seen.append("fermo in %s, riparte da %s (si vede in %s)" % [done.shots[0].b, second.origin, second.stood])
	test._check("la mossa dopo parte da dove lo scatto si è fermato", not spots.is_empty() and good == spots.size(), "%d su %d %s" % [good, spots.size(), "; ".join(seen)])


# Balzo, salto e scavo mirati in mezzo all'acqua e dentro le rocce.
static func _landing_checks(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	var spots: PackedVector2Array = _spots(shape)
	var throws: Array[Array] = [[FLECHE, "furetto_mascherato"], [GROUND_POUND, "lemure"], [UNDERMINE, "talpa_geode"], [FLECHE, "colibri_vortice"]]
	var aimed: int = 0
	var landed: int = 0
	var worst := PackedStringArray()
	for throw: Array in throws:
		var move: TechniqueData = throw[0]
		_give(squad, 0, throw[1], [move])
		var floats: bool = squad._floats(0)
		for spot: Vector2 in spots:
			var from: Vector2 = _run_up(shape, spot, RUN_UP, false)
			var done: Burst = await _launch_from(test, squad, 0, from, [[move, spot, spot]])
			if done.shots.size() != 1:
				continue
			var shot: Shot = done.shots[0]
			aimed += int(shot.a == shot.b and shape.is_free(shot.a, floats) and shot.a.distance_to(shape.nearest_free(spot, floats)) < NEAR)
			var there: bool = done.arrival.distance_to(shot.a) <= Squad.ARRIVE_DISTANCE + NEAR and shape.is_free(done.arrival, floats) and done.leaps == 0
			landed += int(there)
			if not there:
				worst.append("%s: %s invece di %s, %d in salto" % [move.display_name, done.arrival, shot.a, done.leaps])
	var all: int = spots.size() * throws.size()
	test._check("salti e scavi mirati in un ostacolo atterrano sul punto libero più vicino", all > 0 and aimed == all, "%d su %d" % [aimed, all])
	test._check("e il mostro arriva proprio lì, senza un altro salto", landed == all, "%d su %d %s" % [landed, all, "; ".join(worst)])


# Il domatore contro un ostacolo, e chi lancia Riposte dall'altra parte.
static func _riposte_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	_give(squad, 0, "furetto_mascherato", [RIPOSTE])
	var tried: int = 0
	var good: int = 0
	var worst := PackedStringArray()
	for spot: Vector2 in _spots(shape):
		var tamer: Vector2 = shape.nearest_free(spot, false)
		var way: Vector2 = tamer.direction_to(spot)
		var from: Vector2 = shape.nearest_free(spot + way * CanyonChecksSquad.ENEMY_AWAY, false)
		var raw: Vector2 = tamer + tamer.direction_to(from) * RIPOSTE.dash_land_distance
		if shape.is_free(raw, false) or not _blocked_on(shape, from, tamer, false):
			continue
		tried += 1
		var done: Burst = await _launch_from(test, squad, 0, from, [[RIPOSTE, from, from]], tamer)
		if done.shots.size() != 1:
			continue
		var shot: Shot = done.shots[0]
		var right: bool = shot.a == shot.b and shape.is_free(shot.a, false) and shot.a.distance_to(shape.nearest_free(raw, false)) < NEAR \
				and done.arrival.distance_to(shot.a) <= Squad.ARRIVE_DISTANCE + NEAR and done.leaps == 0
		good += int(right)
		if not right:
			worst.append("%s, arriva in %s" % [shot.a, done.arrival])
	test._check("Riposte col domatore contro un ostacolo atterra dove si può stare", tried > 0 and good == tried, "%d su %d %s" % [good, tried, "; ".join(worst)])


# Trappole, esche e creature: il lancio dice il punto in cui stanno davvero.
static func _laid_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	var good: int = 0
	var all: int = 0
	for line: String in ["furetto_mascherato", "colibri_vortice"]:
		for move: TechniqueData in [BEAR_TRAP, HONEYPOT, SPROUTLINGS] as Array[TechniqueData]:
			_give(squad, 0, line, [move])
			for spot: Vector2 in _spots(shape):
				all += 1
				var from: Vector2 = _run_up(shape, spot, RUN_UP, false)
				var done: Burst = await _launch_from(test, squad, 0, from, [[move, spot, spot]])
				good += int(done.shots.size() == 1 and done.shots[0].a == shape.nearest_free(spot, false) and done.shots[0].b == done.shots[0].a)
	test._check("trappole, esche e creature partono dal punto libero, anche da chi fluttua", all > 0 and good == all, "%d su %d" % [good, all])


# Una linea che non è uno scatto passa sopra le rocce e l'acqua.
static func _over_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	_give(squad, 0, "lemure", [RAILSHOT])
	var good: int = 0
	var spots: PackedVector2Array = _spots(shape)
	for spot: Vector2 in spots:
		var from: Vector2 = _run_up(shape, spot, RUN_UP, false)
		var goal: Vector2 = shape.clipped(from, from + from.direction_to(spot) * RAILSHOT.attack_range)
		var done: Burst = await _launch_from(test, squad, 0, from, [[RAILSHOT, from, goal]])
		good += int(done.shots.size() == 1 and _blocked_on(shape, from, goal, true) == _is_rock(shape, spot) and done.shots[0].b.distance_to(goal) < NEAR)
	test._check("una linea che non sposta nessuno passa sopra gli ostacoli", not spots.is_empty() and good == spots.size(), "%d su %d" % [good, spots.size()])


# Un cono e una linea che i colpi legati allungano, mirati contro il bordo.
static func _stretched_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	_give(squad, 0, "lemure", [SPORE_BURST, RAILSHOT])
	squad._linked = MANY_LINKED
	var good: int = 0
	var longer: int = 0
	var out: float = 0.0
	var spots: PackedVector2Array = CanyonChecksAim.places(shape)
	for from: Vector2 in spots:
		var way: Vector2 = from.direction_to(MapShape.nearest_on(from, shape.stop_line()))
		var aims: Array[Array] = []
		for move: TechniqueData in [SPORE_BURST, RAILSHOT] as Array[TechniqueData]:
			aims.append([move, from, shape.clipped(from, from + way * move.attack_range)])
		var done: Burst = await _launch_from(test, squad, 0, from, aims)
		if done.shots.size() != 2:
			continue
		for k: int in 2:
			var end: Vector2 = done.shots[k].b
			longer += int(done.shots[k].grown)
			out = maxf(out, end.distance_to(shape.nearest_inside(end)))
			good += int(end.distance_to(aims[k][2]) < NEAR and end.distance_to(aims[k][1]) > NEAR)
	squad._linked = 0
	test._check("una linea o un cono allungati contro il bordo non lo passano", not spots.is_empty() and longer == spots.size() * 2
			and good == longer and out <= MapShape.ON_LINE, "%d su %d, fuori %.4f" % [good, longer, out])


# La previsione dei colpi legati: uno scatto oltre la roccia, poi un cerchio attorno a chi
# lancia. Di là c'è un nemico che non si prende; di qua due, attorno a dove si ferma.
static func _forecast_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	_give(squad, 0, "furetto_mascherato", [FLASH_STEP, STATIC_PULSE])
	var horde: HordeLinks = test._horde as HordeLinks
	var told: Array[PackedInt32Array] = []
	var keep: Callable = func(reach: PackedInt32Array, _broken: PackedByteArray, _scales: PackedFloat32Array, _linked: PackedVector2Array) -> void:
		told.append(reach)
	var asked: Array[LaunchForecast] = []
	var pass_on: Callable = func(moves: Array[TechniqueData], gems: Array[MoveGemData], aims: PackedVector2Array) -> void:
		for move: TechniqueData in moves:
			asked.append(move.forecast)
		horde.on_link_preview_requested(moves, gems, aims)
	horde.link_preview_changed.connect(keep)
	squad.link_forecast_changed.connect(pass_on)
	var tried: int = 0
	var good: int = 0
	for rock: Vector2 in CanyonChecksSquad._rocks(shape):
		var from: Vector2 = _run_up(shape, rock, LONG_RUN_UP, false)
		var way: Vector2 = from.direction_to(rock)
		var goal: Vector2 = from + way * FLASH_STEP.attack_range
		var stop: Vector2 = shape.reached(from, goal, false)
		var aside: Vector2 = way.orthogonal() * (FLASH_STEP.width * 0.5 + STATIC_PULSE.radius) * 0.5
		# Dal punto di partenza il cerchio non ci arriverebbe.
		if stop.distance_to(from) <= STATIC_PULSE.radius * 1.5 or stop.distance_to(goal) <= STATIC_PULSE.radius:
			continue
		tried += 1
		await _stand(test, squad, 0, from)
		CanyonChecksThings._enemies_at(horde, PackedVector2Array([goal, stop + aside, stop - aside]))
		told.clear()
		asked.clear()
		squad._cooldown_left.fill(0.0)
		squad.on_focus_changed(true)
		squad.on_technique_confirmed(_slot(squad, 0, FLASH_STEP), from, goal)
		squad.on_link_forecast_requested(_slot(squad, 0, STATIC_PULSE), from, from)
		squad.on_unqueue_requested()
		squad.on_focus_changed(false)
		good += int(told.size() == 1 and told[0] == PackedInt32Array([0, 2]) and not asked[0].floats)
	horde._count = 0
	horde.link_preview_changed.disconnect(keep)
	_give(squad, 0, "colibri_vortice", [FLASH_STEP])
	asked.clear()
	squad.on_link_forecast_requested(_slot(squad, 0, FLASH_STEP), Vector2.ZERO, Vector2.RIGHT)
	squad.link_forecast_changed.disconnect(pass_on)
	test._check("la previsione dei colpi legati ferma lo scatto dove si ferma davvero", tried > 0 and good == tried and asked.size() == 1 and asked[0].floats,
			"%d su %d, ultima %s" % [good, tried, told])


# Prima un balzo di là dall'ostacolo, poi uno scatto mirato lungo la riva di qua: corre da
# dove è atterrato, e lì si ferma. A chi fluttua l'acqua non fa niente, la roccia sì.
static func _after_leap_checks(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	for line: String in ["furetto_mascherato", "colibri_vortice"]:
		_give(squad, 0, line, [FLECHE, FLASH_STEP, STATIC_PULSE])
		var floats: bool = squad._floats(0)
		var water := Pairs.new()
		var rock := Pairs.new()
		for spot: Vector2 in _spots(shape):
			var from: Vector2 = _run_up(shape, spot, RUN_UP, false)
			var way: Vector2 = from.direction_to(spot)
			var landing: Vector2 = shape.nearest_free(spot + way * CanyonChecksSquad.ENEMY_AWAY, false)
			for side: float in [-1.0, 1.0]:
				var goal: Vector2 = from + way.orthogonal() * side * FLASH_STEP.attack_range
				if _blocked_on(shape, from, goal, false) or not _blocked_on(shape, landing, goal, false):
					continue
				await _pair(test, squad, shape, from, [[FLECHE, landing, landing], [FLASH_STEP, from, goal]], landing, rock if _is_rock(shape, spot) else water)
		var who: String = "chi fluttua" if floats else "chi cammina"
		test._check("balzo oltre l'acqua, poi scatto lungo la riva di qua (%s): fine, arrivo e previsione d'accordo" % who,
				water.good() and water.uncut == (water.tried if floats else 0), water.told())
		test._check("balzo oltre la roccia, poi scatto di qua (%s): lo stesso" % who, rock.good() and rock.uncut < rock.tried, rock.told())


# Prima uno scatto fermato da un ostacolo, poi uno che dal punto di prima avrebbe la strada
# libera, e da dove il mostro si è fermato no.
static func _after_dash_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	_give(squad, 0, "lemure", [FLASH_STEP, BLAZE_TRAIL, STATIC_PULSE])
	var seen := Pairs.new()
	for spot: Vector2 in _spots(shape):
		var from: Vector2 = _run_up(shape, spot, LONG_RUN_UP, false)
		var first: Vector2 = from + from.direction_to(spot) * FLASH_STEP.attack_range
		var stop: Vector2 = shape.reached(from, first, false)
		if stop.distance_to(first) < NEAR:
			continue
		# Mai una strada che l'ostacolo lo sfiora appena: guardando a passi non si vede.
		for k: int in WAYS:
			var goal: Vector2 = from + Vector2.from_angle(TAU * k / WAYS) * BLAZE_TRAIL.attack_range
			var end: Vector2 = shape.reached(stop, goal, false)
			if _blocked_on(shape, from, goal, false) or end.distance_to(goal) < APART or not _ends_the_way(shape, stop, goal, end, false):
				continue
			await _pair(test, squad, shape, from, [[FLASH_STEP, from, first], [BLAZE_TRAIL, from, goal]], stop, seen)
			break
	test._check("scatto fermato, poi un altro che da lì trova un ostacolo: fine, arrivo e previsione d'accordo", seen.good() and seen.uncut == 0, seen.told())


# Una coppia: la fa partire davvero, poi chiede la previsione con una terza mossa attorno al
# mostro, con due nemici dove è arrivato. stands: da dove deve partire la seconda.
static func _pair(test: CanyonGameTest, squad: Squad, shape: MapShape, from: Vector2, aims: Array[Array], stands: Vector2, seen: Pairs) -> void:
	seen.tried += 1
	var goal: Vector2 = aims[1][2]
	var floats: bool = squad._floats(0)
	test._horde._count = 0
	var done: Burst = await _launch_from(test, squad, 0, from, aims)
	if done.shots.size() != 2:
		seen.worst.append("partite %d mosse" % done.shots.size())
		return
	var last: Shot = done.shots[1]
	var free_way: bool = not _blocked_on(shape, last.origin, goal, floats)
	seen.uncut += int(free_way)
	var right: bool = last.origin.distance_to(stands) <= Squad.ARRIVE_DISTANCE + NEAR and last.b.distance_to(last.target) < SAME \
			and done.arrival.distance_to(last.b) <= Squad.ARRIVE_DISTANCE + NEAR and shape.is_free(done.arrival, floats) and last.a == aims[1][1] \
			and (last.b.distance_to(goal) < NEAR if free_way else _ends_the_way(shape, last.origin, goal, last.b, floats))
	seen.agreed += int(right)
	var aside: Vector2 = Vector2.RIGHT * STATIC_PULSE.radius * 0.4
	var reach: PackedInt32Array = await _foresee(test, squad, from, aims, PackedVector2Array([done.arrival + aside, done.arrival - aside]))
	var foreseen: bool = reach.size() == 3 and reach[2] == 2
	seen.foreseen += int(foreseen)
	if not right or not foreseen:
		seen.worst.append("detto %s, corre a %s, arriva in %s, previsti %s" % [last.b, last.target, done.arrival, reach])


# Quanti ne prenderebbe ogni mossa di queste, più Static Pulse per ultima.
static func _foresee(test: CanyonGameTest, squad: Squad, from: Vector2, aims: Array[Array], enemies: PackedVector2Array) -> PackedInt32Array:
	var horde: HordeLinks = test._horde as HordeLinks
	var told: Array[PackedInt32Array] = []
	var keep: Callable = func(reach: PackedInt32Array, _broken: PackedByteArray, _scales: PackedFloat32Array, _linked: PackedVector2Array) -> void:
		told.append(reach)
	await _stand(test, squad, 0, from)
	CanyonChecksThings._enemies_at(horde, enemies)
	horde.link_preview_changed.connect(keep)
	squad.link_forecast_changed.connect(horde.on_link_preview_requested)
	squad._cooldown_left.fill(0.0)
	squad.on_focus_changed(true)
	for aim: Array in aims:
		squad.on_technique_confirmed(_slot(squad, 0, aim[0]), aim[1], aim[2])
	squad.on_link_forecast_requested(_slot(squad, 0, STATIC_PULSE), from, from)
	for aim: Array in aims:
		squad.on_unqueue_requested()
	squad.on_focus_changed(false)
	squad.link_forecast_changed.disconnect(horde.on_link_preview_requested)
	horde.link_preview_changed.disconnect(keep)
	horde._count = 0
	return told[0] if told.size() == 1 else PackedInt32Array()


# Uno scatto confermato a metà del salto oltre un ostacolo: parte da dove il salto atterra.
static func _mid_leap_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	_give(squad, 0, "lemure", [BLAZE_TRAIL])
	var tried: int = 0
	var good: int = 0
	var worst := PackedStringArray()
	for spot: Vector2 in _spots(shape):
		var here: Vector2 = shape.nearest_free(spot, false)
		var landing: Vector2 = shape.nearest_free(spot + here.direction_to(spot) * CanyonChecksSquad.ENEMY_AWAY, false)
		var middle: Vector2 = (here + landing) * 0.5
		var goal: Vector2 = middle + landing.direction_to(here) * BLAZE_TRAIL.attack_range
		if not _blocked_on(shape, landing, goal, false):
			continue
		tried += 1
		var done: Burst = await _launch_from(test, squad, 0, landing, [[BLAZE_TRAIL, middle, goal]], Vector2.INF, -1, here)
		if done.shots.size() != 1:
			continue
		var shot: Shot = done.shots[0]
		var right: bool = shot.origin.distance_to(landing) < NEAR and shot.b.distance_to(shot.target) < SAME \
				and _ends_the_way(shape, landing, goal, shot.b, false) and done.arrival.distance_to(shot.b) <= Squad.ARRIVE_DISTANCE + NEAR and shape.is_free(done.arrival, false)
		good += int(right)
		if not right:
			worst.append("detto %s, corre a %s, arriva in %s" % [shot.b, shot.target, done.arrival])
	test._check("uno scatto confermato a metà di un salto finisce dove la squadra lo ferma davvero", tried > 0 and good == tried, "%d su %d %s" % [good, tried, "; ".join(worst)])


# Un alleato scatta, e chi ha In formazione lo segue verso un nemico dentro un ostacolo.
static func _formation_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	var formation: PassiveData = _passive_of("colibri_vortice", PassiveData.Effect.FORMATION)
	var tried: int = 0
	var good: int = 0
	var worst := PackedStringArray()
	for line: String in ["lemure", "colibri_vortice"]:
		_give(squad, 0, "furetto_mascherato", [FLASH_STEP])
		_give(squad, 1, line, [RAILSHOT])
		for spot: Vector2 in _spots(shape):
			squad.set_passive(1, formation)
			var floats: bool = squad._floats(1)
			var from: Vector2 = _run_up(shape, spot, RUN_UP, false)
			CanyonChecksThings._enemies_at(test._horde, PackedVector2Array([spot]))
			await _stand(test, squad, 1, from)
			var done: Burst = await _launch_from(test, squad, 0, from, [[FLASH_STEP, from, from + from.direction_to(spot) * FLASH_STEP.attack_range]], Vector2.INF, 1)
			tried += 1
			var right: bool = done.shots.size() == 1 and squad._passive_timer[1] > 0.0 and squad._dash_target[1].distance_to(from) > NEAR \
					and shape.is_free(squad._dash_target[1], floats) and done.arrival.distance_to(squad._dash_target[1]) <= Squad.ARRIVE_DISTANCE + NEAR \
					and shape.is_free(done.arrival, floats) and done.leaps == 0
			good += int(right)
			if not right:
				worst.append("%s verso %s: %s" % [line, squad._dash_target[1], done.arrival])
	test._horde._count = 0
	test._check("In formazione verso un nemico in un ostacolo si ferma dove può stare", tried > 0 and good == tried, "%d su %d %s" % [good, tried, "; ".join(worst)])


# Il domatore è ferito da un nemico dentro un ostacolo: Fare materno.
static func _rush_checks(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	_give(squad, 0, "medusa_ciclope", [RAILSHOT])
	var rush: PassiveData = _passive_of("medusa_ciclope", PassiveData.Effect.MATERNAL_RUSH)
	var hits := PackedVector2Array()
	var keep: Callable = func(_shape: TechniqueData.Shape, a: Vector2, b: Vector2, _size: float, _attack: AttackInfo) -> void: hits.append_array([a, b])
	squad.base_area_attack_fired.connect(keep)
	var spots: PackedVector2Array = _spots(shape)
	var good: int = 0
	var struck: int = 0
	for spot: Vector2 in spots:
		squad.set_passive(0, rush)
		var from: Vector2 = _run_up(shape, spot, RUN_UP, false)
		await _stand(test, squad, 0, from)
		CanyonChecksSquad._threat(squad, spot)
		hits.clear()
		squad.on_tamer_damaged(1)
		var line: PackedVector2Array = hits.duplicate()
		var done: Burst = Burst.new()
		await _until_still(test, squad, 0, done)
		good += int(squad._passive_timer[0] > 0.0 and shape.is_free(done.arrival, false) and done.arrival.distance_to(from) > NEAR
				and done.arrival.distance_to(squad._dash_target[0]) <= Squad.ARRIVE_DISTANCE + NEAR and done.leaps == 0)
		struck += int(line.size() == 2 and line[0] == from and _stops_at_first(shape, from, spot, line[1], false) and line[1].distance_to(squad._dash_target[0]) < NEAR)
	squad.base_area_attack_fired.disconnect(keep)
	test._check("Fare materno verso un nemico in un ostacolo si ferma dove può stare", not spots.is_empty() and good == spots.size(), "%d su %d" % [good, spots.size()])
	test._check("e ferisce solo fin dove arriva", not spots.is_empty() and struck == spots.size(), "%d su %d" % [struck, spots.size()])


# Senza mappa la regola non cambia niente, per nessuna mossa.
static func _every_move_check(test: CanyonGameTest) -> void:
	var count: int = 0
	var same: int = 0
	var a := Vector2(1.5, -2.0)
	var b := Vector2(9.0, 4.0)
	for folder: String in DirAccess.get_directories_at(MOVES):
		if folder == TEST_MOVES:
			continue
		for file: String in DirAccess.get_files_at(MOVES.path_join(folder)):
			var move: TechniqueData = load(MOVES.path_join(folder).path_join(file.trim_suffix(".remap"))) as TechniqueData
			count += 1
			same += int(LaunchForecast.kept(move, a, a, b, null, false) == PackedVector2Array([a, b])
					and LaunchForecast.kept(move, a, b, b, null, true) == PackedVector2Array([b, b]))
	test._check("senza mappa i punti di ogni mossa restano quelli dati", count == MOVE_COUNT and same == count, "%d su %d" % [same, count])


# Una roccia sola, senza bordo e senza griglia.
static func _lone_rock_check(test: CanyonGameTest, shape: MapShape) -> void:
	var rock := MapObstacle.new()
	rock.kind = MapObstacle.Kind.ROCK
	rock.radius = 1.5
	rock.points = PackedVector2Array([Vector2(-3.0, 0.0), Vector2(3.0, 0.0)])
	var lone := MapShape.new()
	lone.rock_room = shape.rock_room
	lone.obstacles = [rock]
	var from := Vector2(0.0, 8.0)
	var beyond := Vector2(0.0, -8.0)
	var inside := Vector2(0.2, 0.5)
	var edge: float = rock.radius + shape.rock_room
	var dash: PackedVector2Array = LaunchForecast.kept(FLASH_STEP, from, from, beyond, lone, false)
	test._check("con una roccia sola, senza bordo né griglia, lo scatto si ferma contro di lei",
			dash[0] == from and dash[1].distance_to(Vector2(0.0, edge)) < NEAR and lone.is_free(dash[1], false), "%s" % [dash])
	var right: bool = true
	for move: TechniqueData in [FLECHE, UNDERMINE, BEAR_TRAP, HONEYPOT, SPROUTLINGS] as Array[TechniqueData]:
		var points: PackedVector2Array = LaunchForecast.kept(move, from, inside, inside, lone, false)
		right = right and points[0] == points[1] and points[0].distance_to(Vector2(0.2, edge)) < NEAR
	for move: TechniqueData in [RAILSHOT, SPORE_BURST, TRIPWIRE] as Array[TechniqueData]:
		right = right and LaunchForecast.kept(move, from, from, beyond, lone, false) == PackedVector2Array([from, beyond])
	test._check("salti e trappole ne escono, linee e coni ci passano sopra", right)
	# Il mostro sta dentro la roccia (non dovrebbe succedere): si parte dal punto libero lì accanto.
	var stuck: PackedVector2Array = LaunchForecast.kept(FLASH_STEP, inside, from, from, lone, false)
	var through: PackedVector2Array = LaunchForecast.kept(FLASH_STEP, inside, from, beyond, lone, false)
	test._check("anche se il mostro sta dentro la roccia lo scatto finisce in un punto libero", stuck[1] == from
			and through[1].distance_to(Vector2(0.2, edge)) < NEAR and lone.is_free(through[1], false), "%s %s" % [stuck, through])


# Una mappa col bordo e nient'altro: gli scatti che non passano dal lancio si fermano lì.
static func _lone_border_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	var fence := MapShape.new()
	fence.cell = shape.cell
	fence.obstacles = shape.obstacles.filter(func(obstacle: MapObstacle) -> bool: return obstacle.kind == MapObstacle.Kind.BORDER)
	squad.map_shape = fence
	var out: float = 0.0
	var ran: int = 0
	var spots: PackedVector2Array = CanyonChecksAim.places(shape)
	for from: Vector2 in spots:
		var edge: Vector2 = MapShape.nearest_on(from, shape.stop_line())
		var end: Vector2 = squad._run_end(0, from, edge + from.direction_to(edge) * CanyonChecksSquad.ENEMY_AWAY)
		out = maxf(out, end.distance_to(edge))
		ran += int(end.distance_to(from) > NEAR)
	squad.map_shape = shape
	test._check("con una mappa di solo bordo In formazione e Fare materno si fermano lì", fence.obstacles.size() == 1 and ran == spots.size() and out < NEAR, "%d corse, scarto %.4f" % [ran, out])


# --- Aiuti ------------------------------------------------------------------------

# Stacca chi ascolta la squadra, per non lasciare in giro fuochi, ralenti e Focus speso.
static func _mute(squad: Squad) -> Array[Dictionary]:
	var heard: Array[Dictionary] = []
	for told: Dictionary in (squad.get_script() as Script).get_script_signal_list():
		for link: Dictionary in squad.get_signal_connection_list(told["name"]):
			heard.append(link)
			(link["signal"] as Signal).disconnect(link["callable"])
	return heard


# Una linea nuova al posto i, con queste mosse oltre alle sue firme.
static func _give(squad: Squad, i: int, line: String, moves: Array[TechniqueData]) -> void:
	squad.replace_monster(i, load(CanyonChecksSquad.LINES % line) as MonsterData, 1, null, moves)
	squad._arrive(i, Vector2.INF)


static func _slot(squad: Squad, i: int, move: TechniqueData) -> int:
	for k: int in squad._techniques.size():
		if squad._technique_owner[k] == i and squad._technique_sources[k] == move:
			return k
	return -1


# Il mostro i fermo in un punto, libero e senza salti in corso.
static func _stand(test: CanyonGameTest, squad: Squad, i: int, at: Vector2) -> void:
	await CanyonChecksSquad._put_over(test, squad, i, at)
	squad._cancel_obstacle_leap(i)
	squad._cancel_sit_leap(i)
	squad._surface_left[i] = 0.0
	squad._dashing[i] = 0
	squad._held[i] = 0


# Mette in coda le mosse del mostro i ([mossa, a, b]) nel Focus, lo chiude e aspetta che
# siano partite tutte e che il mostro watched (se non detto, lui) si sia fermato.
static func _launch_from(test: CanyonGameTest, squad: Squad, i: int, from: Vector2, aims: Array[Array],
		tamer: Vector2 = Vector2.INF, watched: int = -1, leapt_from: Vector2 = Vector2.INF) -> Burst:
	var done := Burst.new()
	await _stand(test, squad, i, from)
	if leapt_from.is_finite():
		# A metà del salto oltre un ostacolo, che atterra in from.
		squad._start_obstacle_leap(i, leapt_from, from)
		squad._world_positions[i] = (leapt_from + from) * 0.5
	if tamer.is_finite():
		test._put_tamer(tamer)
	if watched != -1:
		# Il suo scostamento resta indietro, come quando un ostacolo lo tiene lontano dal posto.
		squad._world_positions[watched] = from
	var keep: Callable = func(_slot: int, technique: TechniqueData, origin: Vector2, a: Vector2, b: Vector2) -> void:
		var shot := Shot.new()
		shot.origin = origin
		shot.a = a
		shot.b = b
		shot.stood = squad._world_positions[i]
		shot.target = squad._dash_target[i]
		shot.grown = technique.launch_growth > 1.0
		done.shots.append(shot)
	squad.technique_launched.connect(keep)
	squad._cooldown_left.fill(0.0)
	squad._launch_held = false
	squad.on_focus_changed(true)
	for aim: Array in aims:
		squad.on_technique_confirmed(_slot(squad, i, aim[0]), aim[1], aim[2])
	squad.on_focus_changed(false)
	var limit: float = test._clock + BURST_LIMIT
	while done.shots.size() < aims.size() and test._clock < limit:
		await CanyonChecksSquad._frame(test)
	await _until_still(test, squad, i if watched == -1 else watched, done)
	squad.technique_launched.disconnect(keep)
	return done


# Aspetta che lo scatto del mostro i finisca, segna dove si vede, e guarda che poi non salti.
static func _until_still(test: CanyonGameTest, squad: Squad, i: int, done: Burst) -> void:
	var limit: float = test._clock + BURST_LIMIT
	while squad._dashing[i] == 1 and test._clock < limit:
		await CanyonChecksSquad._frame(test)
	done.arrival = squad._world_positions[i]
	for n: int in AFTER_FRAMES:
		await CanyonChecksSquad._frame(test)
		done.leaps += int(CanyonChecksSquad.is_flying(squad, i))


# In mezzo alle rocce e in mezzo all'acqua.
static func _spots(shape: MapShape) -> PackedVector2Array:
	var spots: PackedVector2Array = CanyonChecksSquad._rocks(shape)
	spots.append_array(CanyonChecksSquad._water(shape))
	return spots


static func _is_rock(shape: MapShape, spot: Vector2) -> bool:
	return not shape.is_free(spot, true)


# Un punto libero di qua da un ostacolo, con un po' di rincorsa libera.
static func _run_up(shape: MapShape, spot: Vector2, room: float, floats: bool) -> Vector2:
	var near: Vector2 = shape.nearest_free(spot, floats)
	return shape.reached(near, near + spot.direction_to(near) * room, floats)


# Vero se fra due punti c'è un posto in cui non si può stare, guardando a passi.
static func _blocked_on(shape: MapShape, from: Vector2, to: Vector2, floats: bool) -> bool:
	var steps: int = maxi(ceili(from.distance_to(to) / SAMPLE), 1)
	for k: int in steps + 1:
		if not shape.is_free(from.lerp(to, float(k) / steps), floats):
			return true
	return false


# Vero se end è l'ultimo punto libero andando dritti da from a goal, che è di là.
static func _stops_at_first(shape: MapShape, from: Vector2, goal: Vector2, end: Vector2, floats: bool) -> bool:
	var way: Vector2 = from.direction_to(goal)
	return end.distance_to(goal) > NEAR and absf((end - from).cross(way)) < NEAR and not _blocked_on(shape, from, end, floats) \
			and not shape.is_free(end + way * NEAR, floats)


# Come _stops_at_first, ma chi è già contro l'ostacolo può anche non muoversi.
static func _ends_the_way(shape: MapShape, from: Vector2, goal: Vector2, end: Vector2, floats: bool) -> bool:
	return _stops_at_first(shape, from, goal, end, floats) or (end.distance_to(from) < NEAR and not shape.is_free(from.move_toward(goal, NEAR), floats))


static func _passive_of(line: String, effect: PassiveData.Effect) -> PassiveData:
	for stage: StageData in (load(CanyonChecksSquad.LINES % line) as MonsterData).stages:
		for passive: PassiveData in stage.passives:
			if passive.effect == effect:
				return passive
	return null
