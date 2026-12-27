class_name CanyonChecksLeaps
extends RefCounted
## Controlli del passo K3a di docs/PIANO_CANYON.md: nessun balzo passa dentro la pietra. I
## tre archi (il salto oltre un ostacolo, il balzo del lemure seduto, il balzo di una mossa)
## stanno sopra le rocce che hanno sulla strada, e dove non ce ne sono restano quelli di
## sempre. E la talpa, saltando un ostacolo, si vede e non ci guadagna niente.
## Li lancia scripts/ui/canyon_game_test.gd, a partita cominciata, con la squadra da sola e
## senza chi la ascolta (CanyonChecksMoves.squad_alone).

## Quanti sono: li somma expected() di canyon_game_test.gd.
const CHECKS: int = 10
## Di sbieco: gradi dalla perpendicolare alla roccia.
const LEANS: Array[float] = [0.0, 45.0, -45.0]
## La parete è lunga: la si salta in tanti punti.
const WALL_PLACES: int = 3
## Quanto si aspetta al massimo un balzo (secondi).
const LIMIT: float = 4.0
## La prova si lancia con --fixed-fps 60.
const FRAMES_PER_SECOND: float = 60.0
const STEP: float = 0.05
## Da quante distanze diverse, entro un passo, si prova un atterraggio.
const ARRIVALS: int = 24
## I conti in virgola mobile.
const NEAR: float = 0.001
## La salita più ripida di una curva dolce, in volte quella media.
const STEEPEST: float = 1.5


## Un balzo guardato a ogni fotogramma: dove si vede il mostro, e quanto è sollevato.
class Flight:
	var at := PackedVector2Array()
	var lifts := PackedFloat32Array()
	var _squad: Squad
	var _i: int
	var _begun: Callable

	## Comincia a guardare da quando `begun` è vero.
	func _init(test: CanyonGameTest, i: int, begun: Callable) -> void:
		_squad = test._squad
		_i = i
		_begun = begun
		_squad.monster_positions_changed.connect(_look)

	func _look(_positions: PackedVector2Array) -> void:
		if at.is_empty() and not _begun.call():
			return
		var view: Vector3 = _squad._views[_i].global_position
		at.append(Vector2(view.x, view.z))
		lifts.append(_squad._leap_lift[_i])

	func stop() -> void:
		_squad.monster_positions_changed.disconnect(_look)

	func top() -> float:
		var highest: float = 0.0
		for lift: float in lifts:
			highest = maxf(highest, lift)
		return highest

	## Quanto cambia la quota, al massimo, da un fotogramma all'altro, partenza e arrivo
	## compresi.
	func jerk() -> float:
		var most: float = 0.0
		var before: float = 0.0
		for lift: float in lifts:
			most = maxf(most, absf(lift - before))
			before = lift
		return maxf(most, before)


## Cosa si è visto in una fila di balzi sopra le rocce.
class Over:
	var leaps: int = 0
	var landed: int = 0
	var inside: int = 0  # fotogrammi sopra la forma nuda di una roccia
	var low: int = 0  # di quelli, coi piedi sotto la cima
	var deepest: float = 0.0
	var crossed: int = 0  # balzi che una roccia l'hanno passata davvero
	var jerky: int = 0
	var worst: String = ""

	func add(shape: MapShape, flight: Flight, to: Vector2, bound: float) -> void:
		leaps += 1
		landed += int(not flight.at.is_empty() and flight.at[-1].distance_to(to) <= Squad.ARRIVE_DISTANCE + NEAR)
		var here: int = 0
		for k: int in flight.at.size():
			var p: Vector2 = flight.at[k]
			if not CanyonChecksLeaps.on_rock(shape, p):
				continue
			here += 1
			var below: float = shape.roof_at(p) - shape.height_at(p) - flight.lifts[k]
			if below > NEAR:
				low += 1
				if below > deepest:
					deepest = below
					worst = "in %s, alto %.2f" % [p, flight.lifts[k]]
		inside += here
		crossed += int(here > 0)
		if flight.jerk() > bound:
			jerky += 1
			worst += " strappo di %.2f (al più %.2f)" % [flight.jerk(), bound]

	func clear() -> bool:
		return leaps > 0 and crossed == leaps and landed == leaps and low == 0

	func told() -> String:
		return "%d balzi, %d sopra una roccia, %d arrivati; %d fotogrammi sulla pietra, %d sotto la cima, al più di %.2f %s" % [
				leaps, crossed, landed, inside, low, deepest, worst]


static func run(test: CanyonGameTest) -> void:
	await CanyonChecksMoves.squad_alone(test, _all_checks)


static func _all_checks(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	await _obstacle_checks(test, squad, shape)
	await _water_check(test, squad, shape)
	await _usual_check(test, squad, shape)
	await _no_speed_check(test, squad, shape)
	await _sit_check(test, squad, shape)
	await _move_checks(test, squad, shape)
	await _arrival_check(test, squad, shape)
	await _mole_check(test, squad, shape)


# Il salto oltre la parete bassa e ogni masso, nei due versi, dritto e di sbieco.
static func _obstacle_checks(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	CanyonChecksMoves._give(squad, 0, "furetto_mascherato", [])
	var seen := Over.new()
	var bound: float = 0.0
	for way: PackedVector2Array in _crossings(shape):
		await CanyonChecksMoves._stand(test, squad, 0, way[0])
		squad._start_obstacle_leap(0, way[0], way[1])
		var flight: Flight = await _fly(test, 0, func() -> bool: return squad._obstacle_leap[0] == 1)
		bound = _steepest(squad, shape, way, squad.config.obstacle_leap_height, squad.config.obstacle_leap_speed)
		seen.add(shape, flight, way[1], bound)
	test._check("il salto oltre parete e massi passa sopra la pietra, a ogni fotogramma", seen.clear(), seen.told())
	test._check("e sale e scende senza strappi", seen.leaps > 0 and seen.jerky == 0, "%d balzi con uno strappo su %d %s" % [seen.jerky, seen.leaps, seen.worst])


# Sopra l'acqua il salto oltre un ostacolo è quello di sempre.
static func _water_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	CanyonChecksMoves._give(squad, 0, "furetto_mascherato", [])
	var config: SquadConfig = squad.config
	var good: int = 0
	var highest: float = 0.0
	var worst: String = ""
	var waters: PackedVector2Array = CanyonChecksSquad._water(shape)
	for water: Vector2 in waters:
		var from: Vector2 = shape.nearest_free(water, false)
		var to: Vector2 = shape.nearest_free(water + from.direction_to(water) * CanyonChecksSquad.ENEMY_AWAY, false)
		await CanyonChecksMoves._stand(test, squad, 0, from)
		squad._start_obstacle_leap(0, from, to)
		var flight: Flight = await _fly(test, 0, func() -> bool: return squad._obstacle_leap[0] == 1)
		var off: float = _off_usual(flight, from, to, config.obstacle_leap_height)
		highest = maxf(highest, flight.top())
		good += int(off < NEAR and flight.lifts[-1] == 0.0 and flight.top() <= config.obstacle_leap_height)
		worst = "%s scarto %.4f" % [worst, off]
	test._check("sopra il torrente il salto è alto come sempre", not waters.is_empty() and good == waters.size()
			and highest > config.obstacle_leap_height * 0.95, "%d su %d, alto %.2f;%s" % [good, waters.size(), highest, worst])


# Senza niente da scavalcare anche gli altri due archi sono quelli di sempre: sopra l'acqua,
# senza mappa, e con una mappa fatta a mano che non ha il tetto o la griglia.
static func _usual_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	var rock := MapObstacle.new()
	rock.kind = MapObstacle.Kind.ROCK
	rock.radius = 1.5
	rock.points = PackedVector2Array([Vector2(-3.0, 0.0), Vector2(3.0, 0.0)])
	var bare := MapShape.new()
	bare.rock_room = shape.rock_room
	bare.obstacles = [rock]
	var roofless: MapShape = bare.duplicate()
	roofless.cell = shape.cell
	var water: Vector2 = CanyonChecksSquad._water(shape)[0]
	var bank: Vector2 = shape.nearest_free(water, false)
	var over_water := PackedVector2Array([bank, _first_free(shape, water, bank.direction_to(water))])
	var over_rock := PackedVector2Array([Vector2(0.0, 2.6), Vector2(0.0, -2.6)])
	var maps: Array[MapShape] = [shape, null, bare, roofless]
	var leaps: int = 0
	var worst: float = 0.0
	for map: MapShape in maps:
		squad.map_shape = map
		var way: PackedVector2Array = over_water if map == shape else over_rock
		CanyonChecksSquad._put_line(squad, 0, load(CanyonChecksSquad.LINES % "lemure") as MonsterData, 2)
		await _sit_beyond(test, squad, way)
		var flight: Flight = await _fly(test, 0, func() -> bool: return squad._sit_leap[0] == 1)
		leaps += int(flight.top() > squad.monsters[0].leap_height * 0.9)
		worst = maxf(worst, _off_usual(flight, way[0], way[1], squad.monsters[0].leap_height))
		CanyonChecksMoves._give(squad, 0, "furetto_mascherato", [CanyonChecksMoves.FLECHE])
		await _launch_over(test, squad, way)
		flight = await _fly(test, 0, func() -> bool: return squad._dashing[0] == 1)
		var height: float = squad._techniques[CanyonChecksMoves._slot(squad, 0, CanyonChecksMoves.FLECHE)].leap_height
		leaps += int(flight.top() > height * 0.9)
		worst = maxf(worst, _off_usual(flight, way[0], way[1], height))
	squad.map_shape = shape
	test._check("senza rocce sulla strada, senza mappa o senza tetto i balzi sono quelli di sempre", leaps == maps.size() * 2 and worst < NEAR,
			"%d balzi, scarto %.4f" % [leaps, worst])


# Con la velocità a zero nei dati il salto finisce subito: nessuno resta per aria.
static func _no_speed_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	CanyonChecksMoves._give(squad, 0, "furetto_mascherato", [])
	var config: SquadConfig = squad.config
	squad.config = config.duplicate()
	squad.config.obstacle_leap_speed = 0.0
	var way: PackedVector2Array = _crossings(shape)[0]
	await CanyonChecksMoves._stand(test, squad, 0, way[0])
	squad._start_obstacle_leap(0, way[0], way[1])
	for n: int in 3:
		await CanyonChecksSquad._frame(test)
	var there: float = squad._world_positions[0].distance_to(way[1])
	test._check("con la velocità del salto a zero il mostro atterra subito", squad._obstacle_leap[0] == 0 and squad._leap_lift[0] == 0.0 and there < 1.0,
			"a %.2f dall'arrivo" % there)
	squad._cancel_obstacle_leap(0)
	squad.config = config


# Il lemure seduto raggiunge il domatore dall'altra parte di un masso, da solo.
static func _sit_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	# Da adulto sta seduto; prima gira.
	CanyonChecksSquad._put_line(squad, 0, load(CanyonChecksSquad.LINES % "lemure") as MonsterData, 2)
	var data: MonsterData = squad.monsters[0]
	var seen := Over.new()
	for way: PackedVector2Array in _crossings(shape):
		await _sit_beyond(test, squad, way)
		var flight: Flight = await _fly(test, 0, func() -> bool: return squad._sit_leap[0] == 1)
		seen.add(shape, flight, way[1], _steepest(squad, shape, way, data.leap_height, data.leap_speed * squad._stat_multiplier(0, MonsterData.Stat.MOVE_SPEED)))
	test._check("il balzo del lemure seduto passa sopra la pietra, senza strappi", seen.clear() and seen.jerky == 0, "%d con uno strappo; %s" % [seen.jerky, seen.told()])


# Il balzo di Fleche sopra la parete e i massi: ci passa sopra, e atterra quando sempre.
static func _move_checks(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	var move: TechniqueData = CanyonChecksMoves.FLECHE
	CanyonChecksMoves._give(squad, 0, "furetto_mascherato", [move])
	# I numeri del mostro, non quelli del file.
	var slot: int = CanyonChecksMoves._slot(squad, 0, move)
	var speed: float = squad._techniques[slot].dash_speed
	var height: float = squad._techniques[slot].leap_height
	var seen := Over.new()
	var late := PackedStringArray()
	var lasted := PackedInt32Array()
	for way: PackedVector2Array in _crossings(shape):
		await _launch_over(test, squad, way)
		var flight: Flight = await _fly(test, 0, func() -> bool: return squad._dashing[0] == 1)
		seen.add(shape, flight, way[1], _steepest(squad, shape, way, height, speed))
		var frames: int = ceili((way[0].distance_to(way[1]) - Squad.ARRIVE_DISTANCE) / (speed / FRAMES_PER_SECOND) - NEAR)
		lasted.append(flight.at.size())
		if flight.at.size() != frames:
			late.append("%d fotogrammi invece di %d" % [flight.at.size(), frames])
	test._check("il balzo di una mossa passa sopra la pietra, senza strappi", seen.clear() and seen.jerky == 0, "%d con uno strappo; %s" % [seen.jerky, seen.told()])
	test._check("e atterra quando atterrava", seen.leaps > 0 and late.is_empty(), "%s %s" % [lasted, "; ".join(late)])


# Chi arriva da un ostacolo sta sul punto libero già nel fotogramma in cui atterra, non un
# attimo prima, ancora nell'acqua o nella pietra. Da tante distanze: conta dove cade l'ultimo
# passo.
static func _arrival_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	var move: TechniqueData = CanyonChecksMoves.UNDERMINE
	CanyonChecksMoves._give(squad, 0, "talpa_geode", [move])
	var speed: float = squad._techniques[CanyonChecksMoves._slot(squad, 0, move)].dash_speed
	var landed: int = 0
	var wrong: int = 0
	var worst: float = 0.0
	for spot: Vector2 in CanyonChecksMoves._spots(shape):
		var bank: Vector2 = shape.nearest_free(spot, false)
		var goal: Vector2 = shape.nearest_free(spot + bank.direction_to(spot), false)
		for k: int in ARRIVALS:
			var from: Vector2 = bank.move_toward(goal, -speed / FRAMES_PER_SECOND * k / ARRIVALS)
			if not shape.is_free(from, false):
				continue
			await CanyonChecksMoves._stand(test, squad, 0, from)
			squad._hold_position[0] = from
			squad._start_dash(0, goal, speed, true)
			squad._burrow_dash[0] = 1
			while squad._dashing[0] == 1:
				await CanyonChecksSquad._frame(test)
			var at: Vector2 = squad._world_positions[0]
			landed += 1
			wrong += int(not shape.is_free(at, false))
			worst = maxf(worst, at.distance_to(squad._dash_target[0]))
	test._check("chi è portato da una mossa atterra proprio sul punto libero", landed > ARRIVALS and wrong == 0 and worst < NEAR,
			"%d arrivi, %d dentro un ostacolo, al più a %.3f" % [landed, wrong, worst])


# La talpa con Riemersione e la carica piena salta un ostacolo: in volo si vede, e il salto
# non le dà né lo Spuntone né un punto per l'obiettivo. Atterrata torna sotto, e alla prima
# fermata vera esce come sempre.
static func _mole_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	# Dallo stadio 2 ha la carica sotto terra.
	CanyonChecksSquad._put_line(squad, 0, load(CanyonChecksSquad.LINES % "talpa_geode") as MonsterData, 1)
	var resurface: PassiveData = CanyonChecksMoves._passive_of("talpa_geode", PassiveData.Effect.RESURFACE)
	var told: Dictionary[String, int] = {"spuntoni": 0, "obiettivo": 0}
	var under: Array[bool] = []
	var spike: Callable = func(_shape: TechniqueData.Shape, _a: Vector2, _b: Vector2, _size: float, _attack: AttackInfo) -> void: told["spuntoni"] += 1
	var count: Callable = func(_monster: int) -> void: told["obiettivo"] += 1
	var note: Callable = func(_monster: int, below: bool, _at: Vector2) -> void: under.append(below)
	squad.base_area_attack_fired.connect(spike)
	squad.burrow_full_surfaced.connect(count)
	squad.burrow_changed.connect(note)
	var good: int = 0
	var worst := PackedStringArray()
	var spots: PackedVector2Array = CanyonChecksMoves._spots(shape)
	for spot: Vector2 in spots:
		squad.set_passive(0, resurface)
		var from: Vector2 = shape.nearest_free(spot, false)
		var to: Vector2 = spot + from.direction_to(spot) * CanyonChecksSquad.ENEMY_AWAY
		await CanyonChecksMoves._stand(test, squad, 0, from)
		squad._set_underground(0, false, from)
		# Il suo posto è di là, e ha già aspettato: sta camminando sotto terra.
		squad._offsets[0] = to - squad._tamer_pos
		squad._away_seconds[0] = squad.config.obstacle_leap_wait_seconds
		squad._set_underground(0, true, from)
		squad._burrow_charge[0] = squad._burrow_max(0)
		squad._burrow_full_counted[0] = 0
		told["spuntoni"] = 0
		told["obiettivo"] = 0
		under.clear()
		var hidden: int = 0
		var flown: int = 0
		var limit: float = test._clock + LIMIT
		while (flown == 0 or squad._obstacle_leap[0] == 1) and test._clock < limit:
			await CanyonChecksSquad._frame(test)
			if squad._obstacle_leap[0] == 1:
				flown += 1
				hidden += int(not squad._views[0].visible)
		var gained: String = "%s" % told
		var quiet: bool = told["spuntoni"] == 0 and told["obiettivo"] == 0 and under == ([false] as Array[bool])
		# Riprende a girare: torna sotto, sempre in silenzio.
		while squad._underground[0] == 0 and test._clock < limit:
			await CanyonChecksSquad._frame(test)
		quiet = quiet and squad._underground[0] == 1 and told["spuntoni"] == 0 and told["obiettivo"] == 0
		# E una fermata vera vale come sempre, una volta sola.
		squad._held[0] = 1
		squad._hold_position[0] = squad._world_positions[0]
		await CanyonChecksSquad._frame(test)
		squad._held[0] = 0
		var normal: bool = told["spuntoni"] == 1 and told["obiettivo"] == 1 and under == ([false, true, false] as Array[bool])
		good += int(flown > 0 and hidden == 0 and quiet and normal)
		if flown == 0 or hidden > 0 or not quiet or not normal:
			worst.append("%s: in volo %d fotogrammi, %d nascosta, in volo %s, alla fermata %s, sotto %s" % [spot, flown, hidden, gained, told, under])
	squad.base_area_attack_fired.disconnect(spike)
	squad.burrow_full_surfaced.disconnect(count)
	squad.burrow_changed.disconnect(note)
	test._check("la talpa che salta un ostacolo si vede, e il salto non le dà niente", resurface != null and not spots.is_empty() and good == spots.size(),
			"%d su %d %s" % [good, spots.size(), "; ".join(worst)])


# --- Aiuti ------------------------------------------------------------------------

# Il mostro 0, seduto da una parte, col domatore dall'altra: lo raggiungerà con un balzo.
static func _sit_beyond(test: CanyonGameTest, squad: Squad, way: PackedVector2Array) -> void:
	await CanyonChecksMoves._stand(test, squad, 0, way[0])
	test._put_tamer(way[1] + way[0].direction_to(way[1]) * squad.monsters[0].guard_distance)
	squad._offsets[0] = way[0] - squad._tamer_pos
	squad._check_timer[0] = 0.0


# Il mostro 0 lancia Fleche dall'altra parte, dalla coda vera.
static func _launch_over(test: CanyonGameTest, squad: Squad, way: PackedVector2Array) -> void:
	await CanyonChecksMoves._stand(test, squad, 0, way[0])
	squad._cooldown_left.fill(0.0)
	squad._launch_held = false
	squad.on_focus_changed(true)
	squad.on_technique_confirmed(CanyonChecksMoves._slot(squad, 0, CanyonChecksMoves.FLECHE), way[1], way[1])
	squad.on_focus_changed(false)


# Quanto un balzo si scosta, al massimo, da mezza onda alta height.
static func _off_usual(flight: Flight, from: Vector2, to: Vector2, height: float) -> float:
	var off: float = absf(flight.lifts[-1])
	for k: int in flight.at.size() - 1:
		off = maxf(off, absf(flight.lifts[k] - sin(PI * from.distance_to(flight.at[k]) / from.distance_to(to)) * height))
	return off


# Guarda il mostro i per tutto un balzo: finché `flying` torna falso, atterraggio compreso.
static func _fly(test: CanyonGameTest, i: int, flying: Callable) -> Flight:
	var limit: float = test._clock + LIMIT
	var flight := Flight.new(test, i, flying)
	while (flight.at.is_empty() or flying.call()) and test._clock < limit:
		await CanyonChecksSquad._frame(test)
	flight.stop()
	return flight


# Da una parte all'altra di ogni roccia dentro il campo: [partenza, arrivo], nei due versi.
static func _crossings(shape: MapShape) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for rock: MapObstacle in shape.obstacles:
		if rock.kind != MapObstacle.Kind.ROCK:
			continue
		var last: int = rock.points.size() - 1
		var places: int = WALL_PLACES if last > 1 else 1
		for n: int in places:
			var k: int = last * (2 * n + 1) / (2 * places)
			var middle: Vector2 = (rock.points[k] + rock.points[mini(k + 1, last)]) * 0.5
			var across: Vector2 = rock.points[k].direction_to(rock.points[mini(k + 1, last)]).orthogonal()
			for lean: float in LEANS:
				var way: Vector2 = across.rotated(deg_to_rad(lean))
				var ends := PackedVector2Array([_first_free(shape, middle, -way), _first_free(shape, middle, way)])
				out.append(ends)
				out.append(PackedVector2Array([ends[1], ends[0]]))
	return out


static func _first_free(shape: MapShape, from: Vector2, way: Vector2) -> Vector2:
	var at: Vector2 = from
	while not shape.is_free(at, false):
		at += way * STEP
	return at


## Vero se il punto sta sopra la forma nuda di una roccia dentro il campo.
static func on_rock(shape: MapShape, p: Vector2) -> bool:
	for rock: MapObstacle in shape.obstacles:
		if rock.kind == MapObstacle.Kind.ROCK and MapShape.nearest_on(p, rock.points).distance_to(p) <= rock.radius:
			return true
	return false


# Di quanto può cambiare la quota in un fotogramma, al massimo: salire lassù in
# obstacle_leap_rise unità di strada (o in metà balzo), dolcemente.
static func _steepest(squad: Squad, shape: MapShape, way: PackedVector2Array, height: float, speed: float) -> float:
	var tallest: float = 0.0
	var length: float = way[0].distance_to(way[1])
	for k: int in ceili(length / STEP) + 1:
		var p: Vector2 = way[0].move_toward(way[1], k * STEP)
		tallest = maxf(tallest, shape.roof_at(p) - shape.height_at(p))
	var peak: float = maxf(height, tallest + squad.config.obstacle_leap_clearance)
	return STEEPEST * peak * speed / FRAMES_PER_SECOND / minf(squad.config.obstacle_leap_rise, length * 0.5) + NEAR
