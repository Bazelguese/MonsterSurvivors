class_name CanyonChecksSquad
extends RefCounted
## Controlli del passo K3a di docs/PIANO_CANYON.md, compito 3: i mostri della squadra
## girano attorno a torrente, parete e massi, e se il loro posto resta lontano lo
## raggiungono con un salto. Li lancia scripts/ui/canyon_game_test.gd, a partita cominciata.
## Domatore e squadra da soli: il resto della partita è fermo. I posti si cercano sulla
## mappa. Dove si può stare lo dice MapShape.is_free, provata per conto suo in
## map_obstacles_test.gd.

## Quanti sono: li somma EXPECTED_CHECKS di canyon_game_test.gd.
const CHECKS: int = 16
const LINES: String = "res://data/monsters/%s.tres"
## Le squadre: tutti i modi di muoversi (nome della linea, stadio).
const TEAMS: Array[Array] = [
	[["colibri_vortice", 0], ["furetto_mascherato", 0], ["lemure", 0]],
	[["lumaca_felce", 0], ["medusa_ciclope", 0], ["talpa_geode", 0]],
	[["tartaruga_cyborg", 0], ["tasso_occhi", 0], ["talpa_geode", 1]],
	[["medusa_ciclope", 2], ["lemure", 2], ["tartaruga_cyborg", 2]],
]
## Accanto a quanti posti si porta il domatore, metà sull'acqua e metà sulle rocce, e per
## quanto ci resta; poi cammina lungo l'ostacolo.
const PLACES: int = 6
const STAND_SECONDS: float = 8.0
const WALK_SECONDS: float = 4.0
## Ogni quanto i nemici finti cambiano parte, e quanto stanno lontani.
const TURN_SECONDS: float = 2.0
const ENEMY_AWAY: float = 7.0
## Rientrando al suo posto un mostro corre al massimo a tante volte la sua velocità.
const CATCH_UP: float = 3.0
const NEAR: float = 0.01
## Quanto si aspetta al massimo un salto già partito (secondi).
const LANDING_SECONDS: float = 1.0
## Il passo del domatore che attraversa torrente o roccia, a fotogramma.
const CROSS_STEP: float = 0.05


## Quello che si è visto guardando ogni fotogramma.
class Watch:
	var frames: int = 0
	var blocked: int = 0  # mostri a terra dove non possono stare
	var fast: int = 0  # passi più lunghi del dovuto
	var leaps: int = 0
	var over_water: int = 0  # volte in cui uno a terra stava sopra l'acqua
	var held_off: int = 0  # volte in cui il posto voluto non era libero
	var worst: String = ""
	var _last: PackedVector2Array = PackedVector2Array()
	var _flying: PackedByteArray = PackedByteArray()
	var _tamer: Vector2

	func start(squad: Squad) -> void:
		_last = squad._world_positions.duplicate()
		_flying.resize(_last.size())
		_flying.fill(0)
		_tamer = squad._tamer_pos

	func look(squad: Squad, shape: MapShape, delta: float) -> void:
		frames += 1
		for i: int in squad.monsters.size():
			if squad._is_out(i):
				continue
			var at: Vector2 = squad._world_positions[i]
			var floats: bool = squad._floats(i)
			var flying: bool = CanyonChecksSquad.is_flying(squad, i)
			held_off += int(not shape.is_free(squad._tamer_pos + squad._offsets[i], floats))
			if flying and _flying[i] == 0:
				leaps += 1
			if not flying:
				if not shape.is_free(at, floats):
					blocked += 1
					worst = "%s in %s" % [squad.monsters[i].display_name, at]
				over_water += int(floats and not shape.is_free(at, false))
				var most: float = squad._move_speed(i) * delta * CATCH_UP + _tamer.distance_to(squad._tamer_pos) + NEAR
				if _flying[i] == 0 and at.distance_to(_last[i]) > most:
					fast += 1
					worst = "%s da %s a %s" % [squad.monsters[i].display_name, _last[i], at]
			_flying[i] = int(flying)
			_last[i] = at
		_tamer = squad._tamer_pos


static func run(test: CanyonGameTest) -> void:
	RenderingServer.render_loop_enabled = false
	var squad: Squad = test._squad
	var shape: MapShape = squad.map_shape
	var modes: Dictionary[Node, Node.ProcessMode] = {}
	for node: Node in test.get_node(^"Main").get_children():
		if node != squad:
			modes[node] = node.process_mode
			node.process_mode = Node.PROCESS_MODE_DISABLED
	# Nessun nemico da colpire: contano solo i movimenti.
	test._horde._count = 0
	var before: Array[MonsterData] = squad.monsters.slice(0, 3)
	await _around_checks(test, squad, shape)
	await _across_check(test, squad, shape)
	await _float_check(test, squad, shape)
	await _swap_check(test, squad, shape)
	await _polyp_checks(test, squad, shape)
	await _down_check(test, squad, shape)
	await _arrive_check(test, squad, shape)
	await _gather_check(test, squad, shape)
	await _carried_checks(test, squad, shape)
	await _other_map_checks(test, squad, shape)
	for i: int in before.size():
		_put_line(squad, i, before[i], 0)
	test._put_tamer(shape.start)
	for node: Node in modes:
		node.process_mode = modes[node]
	await test._seconds(0.5)
	RenderingServer.render_loop_enabled = true


# Il domatore accanto a sei ostacoli, con ogni modo di muoversi.
static func _around_checks(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	var seen := Watch.new()
	var spots: PackedVector2Array = _places(shape)
	for team: Array in TEAMS:
		_put_team(squad, team)
		for spot: Vector2 in spots:
			await _move_there(test, squad, spot)
			seen.start(squad)
			var goal: Vector2 = spots[(spots.find(spot) + 1) % spots.size()]
			var walk: float = test._clock + STAND_SECONDS
			while test._clock < walk + WALK_SECONDS:
				_enemies(squad, floori((walk - test._clock) / TURN_SECONDS))
				var delta: float = await _frame(test)
				seen.look(squad, shape, delta)
				if test._clock >= walk:
					var at: Vector2 = squad._tamer_pos
					test._put_tamer(shape.stepped(at, at.move_toward(goal, test._tamer.data.move_speed * delta), false))
	test._check("accanto a torrente, parete e massi i mostri stanno sempre dove possono",
			spots.size() == PLACES and seen.held_off > 0 and seen.blocked == 0,
			"%d posti, %d fotogrammi, %d volte il posto era occupato; sbagliati %d %s" % [spots.size(), seen.frames, seen.held_off, seen.blocked, seen.worst])
	test._check("e nessuno passa di là senza un salto", seen.leaps > 0 and seen.fast == 0,
			"%d salti, %d passi troppo lunghi %s" % [seen.leaps, seen.fast, seen.worst])


# Il furetto va dove sono i nemici: dall'altra parte del torrente.
static func _across_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	_put_team(squad, [["furetto_mascherato", 0], ["furetto_mascherato", 0], ["furetto_mascherato", 0]])
	var tried: int = 0
	var good: int = 0
	var waited := PackedStringArray()
	var config: SquadConfig = squad.config
	for water: Vector2 in _water(shape):
		var bank: Vector2 = shape.nearest_free(water, false)
		var across: Vector2 = bank.direction_to(water)
		if not shape.is_free(bank + across * ENEMY_AWAY, false):
			continue
		tried += 1
		await _move_there(test, squad, bank)
		_threat(squad, bank + across * ENEMY_AWAY * 2.0)
		var away: float = 0.0
		var leapt: bool = false
		var limit: float = test._clock + config.obstacle_leap_wait_seconds + 3.0
		while test._clock < limit and not (leapt and not is_flying(squad, 0)):
			var delta: float = await _frame(test)
			if is_flying(squad, 0):
				leapt = true
			elif squad._world_positions[0].distance_to(squad._tamer_pos + squad._offsets[0]) > config.obstacle_leap_gap:
				away += delta
		var at: Vector2 = squad._world_positions[0]
		good += int(leapt and away >= config.obstacle_leap_wait_seconds - 0.1 and away <= config.obstacle_leap_wait_seconds + 1.0
				and shape.is_free(at, false) and (at - water).dot(across) > 0.0
				and at.distance_to(shape.nearest_free(squad._tamer_pos + squad._offsets[0], false)) < 0.5)
		waited.append("%.1f" % away)
	test._check("chi ha il posto oltre il torrente ci salta, e atterra dove può stare", tried > 0 and good == tried,
			"%d su %d, dopo secondi: %s" % [good, tried, ", ".join(waited)])


# Il domatore attraversa il torrente dritto: chi fluttua lo segue sopra l'acqua.
static func _float_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	_put_team(squad, [["colibri_vortice", 0], ["medusa_ciclope", 2], ["colibri_vortice", 2]])
	var seen := Watch.new()
	for water: Vector2 in _water(shape):
		var bank: Vector2 = shape.nearest_free(water, false)
		var way: Vector2 = bank.direction_to(water) * ENEMY_AWAY
		await _move_there(test, squad, water - way)
		seen.start(squad)
		var end: float = test._clock + STAND_SECONDS
		while test._clock < end:
			_enemies(squad, floori((end - test._clock) / TURN_SECONDS))
			seen.look(squad, shape, await _frame(test))
			test._put_tamer(squad._tamer_pos.move_toward(water + way, CROSS_STEP))
	# Contro le rocce, invece, si fermano anche loro.
	var rocks := Watch.new()
	for rock: Vector2 in _rocks(shape):
		var side: Vector2 = shape.nearest_free(rock, true)
		var way: Vector2 = side.direction_to(rock) * ENEMY_AWAY
		await _move_there(test, squad, rock - way)
		rocks.start(squad)
		var end: float = test._clock + STAND_SECONDS
		while test._clock < end:
			_enemies(squad, floori((end - test._clock) / TURN_SECONDS))
			rocks.look(squad, shape, await _frame(test))
			test._put_tamer(squad._tamer_pos.move_toward(rock + way, CROSS_STEP))
	test._check("chi fluttua passa sopra l'acqua senza saltare", seen.over_water > 0 and seen.leaps == 0 and seen.blocked == 0 and seen.fast == 0,
			"%d volte sopra l'acqua, %d salti, %d sbagliati %s" % [seen.over_water, seen.leaps, seen.blocked + seen.fast, seen.worst])
	test._check("ma non entra nelle rocce", rocks.held_off > 0 and rocks.blocked == 0 and rocks.fast == 0,
			"%d volte il posto era nella roccia, %d sbagliati %s" % [rocks.held_off, rocks.blocked + rocks.fast, rocks.worst])


# Un mostro che cammina entra al posto di uno che vola sopra l'acqua.
static func _swap_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	var reserve: ReserveSystem = test.get_node(^"Main/Reserve")
	var told: Array[PackedByteArray] = []
	var keep: Callable = func(floats: PackedByteArray) -> void: told.append(floats)
	squad.monster_floats_changed.connect(keep)
	_put_team(squad, [["colibri_vortice", 0], ["furetto_mascherato", 0], ["medusa_ciclope", 0]])
	var known: bool = not told.is_empty() and told[-1].slice(0, 3) == PackedByteArray([1, 0, 0])
	squad.set_stage(2, 1)
	known = known and told[-1].slice(0, 3) == PackedByteArray([1, 0, 1])
	squad.add_monster(load(LINES % "furetto_mascherato") as MonsterData, 1, null)
	var newcomer: int = squad.monsters.size() - 1
	known = known and told[-1] == PackedByteArray([1, 0, 1, 0])
	var good: int = 0
	var spots: PackedVector2Array = _water(shape)
	var swapped: int = 0
	for water: Vector2 in spots:
		await _put_over(test, squad, 0, water)
		var arrived := PackedVector2Array()
		var note: Callable = func(at: Vector2, _radius: float, _color: Color) -> void: arrived.append(at)
		squad.monster_entered.connect(note)
		told.clear()
		swapped += int(reserve.swap(0, newcomer))
		squad.monster_entered.disconnect(note)
		known = known and told.size() == 1
		var free: bool = arrived.size() == 1 and shape.is_free(arrived[0], false) \
				and arrived[0].distance_to(shape.nearest_free(water, false)) < NEAR
		for n: int in 3:
			await _frame(test)
			free = free and (is_flying(squad, newcomer) or shape.is_free(squad._world_positions[newcomer], false))
		good += int(free)
		reserve.swap(newcomer, 0)
	squad.monster_floats_changed.disconnect(keep)
	test._check("chi cammina ed entra al posto di uno che vola va sulla riva", swapped == spots.size() and good == spots.size(),
			"%d su %d" % [good, spots.size()])
	test._check("la squadra dice chi fluttua", known, "%s" % [told])


# La medusa evoluta torna polipo sopra l'acqua, da libera e con una mossa in coda.
static func _polyp_checks(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	var moved: Dictionary[bool, int] = {false: 0, true: 0}
	var wrong := PackedStringArray()
	var spots: PackedVector2Array = _water(shape)
	for queued: bool in [false, true]:
		for water: Vector2 in spots:
			_put_team(squad, [["medusa_ciclope", 2], ["furetto_mascherato", 0], ["lemure", 0]])
			await _put_over(test, squad, 0, water)
			if queued:
				squad.on_focus_changed(true)
				squad.on_technique_confirmed(squad._technique_owner.find(0), water, water)
			squad.on_monster_saved_itself(0)
			var stuck: int = 0
			var flew: bool = false
			var limit: float = test._clock + LANDING_SECONDS
			while test._clock < limit:
				await _frame(test)
				flew = flew or is_flying(squad, 0)
				stuck += int(not is_flying(squad, 0) and not shape.is_free(squad._world_positions[0], false))
			var at: Vector2 = squad._world_positions[0]
			var kept: bool = not queued or (squad._held[0] == 1 and squad._hold_position[0].distance_to(at) < NEAR)
			if flew and stuck == 0 and kept and shape.is_free(at, false):
				moved[queued] += 1
			else:
				wrong.append("%s da %s, %d fermo sull'acqua" % [at, water, stuck])
			if queued:
				squad.on_unqueue_requested()
				squad.on_focus_changed(false)
	test._check("la medusa che torna polipo sopra l'acqua salta a riva", moved[false] == spots.size(), "%d su %d %s" % [moved[false], spots.size(), ", ".join(wrong)])
	test._check("anche con una mossa in coda, che partirà da lì", moved[true] == spots.size(), "%d su %d" % [moved[true], spots.size()])


# A terra sulla riva: il domatore ci arriva.
static func _down_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	_put_team(squad, [["colibri_vortice", 0], ["furetto_mascherato", 0], ["lemure", 0]])
	var health: MonsterHealth = test.get_node(^"Main/MonsterHealth")
	var good: int = 0
	var spots: PackedVector2Array = _water(shape)
	for water: Vector2 in spots:
		await _put_over(test, squad, 0, water)
		var from: Vector2 = squad._world_positions[0]
		squad.on_monster_knocked_out(0)
		await _frame(test)
		var at: Vector2 = squad._world_positions[0]
		var tamer: Vector2 = shape.stepped(shape.nearest_free(from, false), at, false)
		good += int(not shape.is_free(from, false) and shape.is_free(at, false) and at.distance_to(tamer) <= health.config.tamer_revive_radius
				and test._flat(squad._views[0].global_position).distance_to(at) < NEAR)
		squad.on_monster_revived(0, true)
		await _frame(test)
		good -= int(squad._world_positions[0].distance_to(at) > 1.0)
	test._check("chi vola e va a terra sopra l'acqua cade sulla riva", good == spots.size(), "%d su %d" % [good, spots.size()])


# Un mostro reclutato compare dove stava l'élite, anche in mezzo a una roccia o all'acqua.
static func _arrive_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	_put_team(squad, [["furetto_mascherato", 0], ["medusa_ciclope", 0], ["lemure", 2]])
	var spots: PackedVector2Array = _rocks(shape)
	spots.append_array(_water(shape))
	var good: int = 0
	for spot: Vector2 in spots:
		await _move_there(test, squad, shape.nearest_free(spot, false))
		for i: int in 3:
			squad._arrive(i, spot)
			var there: bool = squad._world_positions[i].distance_to(shape.nearest_free(spot, false)) < NEAR
			squad._arrive(i, Vector2.INF)
			good += int(there and shape.is_free(squad._world_positions[i], false))
	test._check("chi arriva col patto compare dove può stare", good == spots.size() * 3, "%d su %d" % [good, spots.size() * 3])


# L'All-Out col domatore contro una roccia o l'acqua.
static func _gather_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	var seen := Watch.new()
	var far: float = 0.0
	for spot: Vector2 in _places(shape):
		await _move_there(test, squad, spot)
		_threat(squad, spot + Vector2.DOWN * ENEMY_AWAY)
		await test._seconds(0.5)
		seen.start(squad)
		squad.on_gather_requested(0.4)
		while squad._gather_left > 0.0:
			await _frame(test)
			seen.look(squad, shape, 1.0)
			if squad._gather_left > 0.0 and squad._gather_left < 0.1:
				for i: int in 3:
					far = maxf(far, squad._world_positions[i].distance_to(shape.nearest_free(squad._tamer_pos + squad._offsets[i], false)))
	test._check("raccolti per l'All-Out contro un ostacolo stanno dove possono", seen.frames > 0 and seen.blocked == 0 and far < NEAR,
			"%d fotogrammi, %d sbagliati, scarto %.3f %s" % [seen.frames, seen.blocked, far, seen.worst])


# Balzi e scavi di una mossa passano sopra e sotto gli ostacoli; uno scatto a terra no.
static func _carried_checks(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	_put_team(squad, [["furetto_mascherato", 0], ["talpa_geode", 0], ["lemure", 0]])
	var spots: PackedVector2Array = _rocks(shape)
	spots.append_array(_water(shape))
	var bent: float = 0.0
	var flights: int = 0
	var extra: int = 0
	var ground := Watch.new()
	for spot: Vector2 in spots:
		var from: Vector2 = shape.nearest_free(spot, false)
		var to: Vector2 = shape.nearest_free(spot + from.direction_to(spot) * ENEMY_AWAY, false)
		for i: int in 3:
			await _move_there(test, squad, from)
			await _put_over(test, squad, i, from)
			squad._hold_position[i] = from
			squad._start_dash(i, to, 24.0, i < 2)
			if i == 0:
				squad._leap_from[i] = from
				squad._leap_height[i] = 1.0
			elif i == 1:
				squad._burrow_dash[i] = 1
			ground.start(squad)
			while squad._dashing[i] == 1:
				var delta: float = await _frame(test)
				var at: Vector2 = squad._world_positions[i]
				if i == 2:
					ground.frames += 1
					ground.blocked += int(not shape.is_free(at, false))
				else:
					# Il bordo la tiene dentro anche in volo, come prima.
					bent = maxf(bent, at.distance_to(shape.nearest_inside(squad._hold_position[i])))
			if i < 2:
				flights += int(squad._world_positions[i].distance_to(to) <= Squad.ARRIVE_DISTANCE + NEAR)
				await _frame(test)
				extra += int(is_flying(squad, i) and squad._dashing[i] == 0)
	test._check("un balzo e uno scavo passano gli ostacoli e atterrano dove devono", flights == spots.size() * 2 and bent < NEAR and extra == 0,
			"%d su %d, piega %.3f, salti in più %d" % [flights, spots.size() * 2, bent, extra])
	test._check("uno scatto a terra non ci passa", ground.frames > 0 and ground.blocked == 0, "%d fotogrammi, %d sbagliati" % [ground.frames, ground.blocked])


# Una mappa con una roccia sola e nessun bordo, e nessuna mappa.
static func _other_map_checks(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	var rock := MapObstacle.new()
	rock.kind = MapObstacle.Kind.ROCK
	rock.radius = 1.5
	rock.points = PackedVector2Array([Vector2(-3.0, 0.0), Vector2(3.0, 0.0)])
	var lone := MapShape.new()
	lone.cell = shape.cell
	lone.rock_room = shape.rock_room
	lone.obstacles = [rock]
	_put_team(squad, TEAMS[0])
	for other: MapShape in [lone, null] as Array[MapShape]:
		squad.map_shape = other
		var seen := Watch.new()
		var moved: float = 0.0
		var there: float = 0.0
		await _move_there(test, squad, Vector2(0.0, 4.0))
		seen.start(squad)
		var end: float = test._clock + STAND_SECONDS
		while test._clock < end:
			_enemies(squad, floori((end - test._clock) / TURN_SECONDS))
			seen.look(squad, lone, await _frame(test))
			for i: int in 3:
				var wanted: Vector2 = squad._tamer_pos + squad._offsets[i]
				moved = maxf(moved, wanted.distance_to(squad._world_positions[i]))
				there = maxf(there, squad._world_positions[i].length())
		if other != null:
			# Molto oltre il quadrato dell'arena non c'è niente che fermi.
			var out: Vector2 = Vector2.ONE * test._tamer.arena.size
			await _move_there(test, squad, out)
			await test._seconds(1.0)
			for i: int in 3:
				seen.blocked += int(squad._world_positions[i].distance_to(squad._tamer_pos + squad._offsets[i]) > NEAR)
			test._check("con una roccia sola e senza bordo vale la roccia", seen.held_off > 0 and seen.blocked == 0 and seen.fast == 0,
					"%d volte il posto era nella roccia, %d sbagliati %s" % [seen.held_off, seen.blocked + seen.fast, seen.worst])
		else:
			test._check("senza mappa ognuno sta al suo posto, anche lì", moved == 0.0 and seen.blocked > 0 and seen.leaps == 0,
					"scarto %.4f, %d volte dove c'era la roccia" % [moved, seen.blocked])
	squad.map_shape = shape


# --- Aiuti ------------------------------------------------------------------------

## Vero se un mostro è staccato da terra, o sotto: in un balzo, in un salto, in uno scavo.
static func is_flying(squad: Squad, i: int) -> bool:
	return squad._leap_lift[i] > 0.0 or squad._sit_leap[i] == 1 or (squad._dashing[i] == 1 and squad._burrow_dash[i] == 1)


# Un fotogramma; restituisce quanto è durato.
static func _frame(test: CanyonGameTest) -> float:
	var before: float = test._clock
	await test.get_tree().process_frame
	return test._clock - before


static func _put_team(squad: Squad, team: Array) -> void:
	for i: int in team.size():
		_put_line(squad, i, load(LINES % team[i][0]) as MonsterData, team[i][1])


static func _put_line(squad: Squad, i: int, data: MonsterData, stage: int) -> void:
	squad.replace_monster(i, data, 1, null)
	squad.set_stage(i, stage)
	squad._arrive(i, Vector2.INF)


# Il domatore in un posto, coi mostri attorno a lui.
static func _move_there(test: CanyonGameTest, squad: Squad, at: Vector2) -> void:
	test._put_tamer(at)
	for i: int in squad.monsters.size():
		if not squad._is_out(i):
			squad._arrive(i, Vector2.INF)
	await _frame(test)
	await _frame(test)


# Un mostro proprio in un punto, col domatore lì accanto.
static func _put_over(test: CanyonGameTest, squad: Squad, i: int, at: Vector2) -> void:
	test._put_tamer(at)
	await _frame(test)
	squad._world_positions[i] = at
	squad._offsets[i] = Vector2.ZERO


# Nemici finti da una parte del domatore, un'altra a ogni giro.
static func _enemies(squad: Squad, turn: int) -> void:
	_threat(squad, squad._tamer_pos + Vector2.from_angle(PI * 0.5 * turn + 0.3) * ENEMY_AWAY, posmod(turn, 4))


static func _threat(squad: Squad, at: Vector2, side: int = 0) -> void:
	var sides := PackedInt32Array([0, 0, 0, 0])
	sides[side] = 1
	squad.on_threat_updated(true, at, sides, at, at)


# I posti accanto a cui si porta il domatore: metà sulla riva, metà contro le rocce.
static func _places(shape: MapShape) -> PackedVector2Array:
	var out := PackedVector2Array()
	var middles: PackedVector2Array = _water(shape)
	middles.append_array(_rocks(shape))
	for p: Vector2 in middles:
		out.append(shape.nearest_free(p, false))
	return out


# Punti in mezzo all'acqua, sparsi: dove può stare solo chi fluttua.
static func _water(shape: MapShape) -> PackedVector2Array:
	var wet := PackedVector2Array()
	for obstacle: MapObstacle in shape.obstacles:
		if obstacle.kind == MapObstacle.Kind.WATER:
			for p: Vector2 in obstacle.points:
				var bank: Vector2 = shape.nearest_free(p, false)
				# Lontano dai guadi e dalle bocche: di là c'è posto.
				if shape.is_free(p, true) and bank.distance_to(p) > obstacle.radius and shape.is_free(p + bank.direction_to(p) * ENEMY_AWAY, false):
					wet.append(p)
	return _spread(wet)


# In mezzo alle rocce dentro il campo, dalla più lunga.
static func _rocks(shape: MapShape) -> PackedVector2Array:
	var rocks: Array[MapObstacle] = shape.obstacles.filter(func(obstacle: MapObstacle) -> bool: return obstacle.kind == MapObstacle.Kind.ROCK)
	rocks.sort_custom(func(a: MapObstacle, b: MapObstacle) -> bool: return a.points.size() > b.points.size())
	var out := PackedVector2Array()
	for rock: MapObstacle in rocks.slice(0, PLACES / 2):
		var middle: int = rock.points.size() / 2
		out.append((rock.points[middle - 1] + rock.points[middle]) * 0.5)
	return out


# Metà dei posti, alla stessa distanza nell'elenco.
static func _spread(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k: int in mini(PLACES / 2, points.size()):
		out.append(points[(2 * k + 1) * points.size() / PLACES])
	return out
