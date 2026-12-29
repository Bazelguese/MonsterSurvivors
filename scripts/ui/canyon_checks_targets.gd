class_name CanyonChecksTargets
extends RefCounted
## Controlli del passo K4b di docs/PIANO_CANYON.md, compito 4: chi tira proiettili sceglie il
## nemico più vicino che il colpo raggiunge, e se non ne raggiunge nessuno tira al più vicino.
## Li lancia scripts/ui/canyon_game_test.gd, a partita cominciata. Gli attacchi base e
## Needlestorm sono quelli veri della squadra; i proiettili volano davvero, a passi dati da
## qui. Se una roccia sta in mezzo si giudica con le forme degli ostacoli (CanyonChecksShots),
## non con la domanda che usa il gioco.

## Quanti sono: li somma expected() di canyon_game_test.gd.
const CHECKS: int = 15
const NEEDLESTORM: TechniqueData = preload("res://data/moves/air/needlestorm.tres")
const CORRUPTION: TypeData = preload("res://data/types/corruption.tres")
const SHOOTERS: Array[String] = ["colibri_vortice", "lemure", "barracuda"]
const FRAME: float = 1.0 / 60.0
const MOST_FRAMES: int = 600
## Quanto più in là di dove ci si può fermare stanno, contro una roccia, chi spara e chi si nasconde.
const OFF_ROCK: float = 0.2
## Quanto spazio dalle rocce ha la strada di un colpo che deve arrivare, e di quanto entra nella
## pietra quello che non deve.
const OPEN: float = 0.5
const DEEP: float = -0.1
## Di quanto chi è libero sta più lontano di chi è nascosto.
const FARTHER: float = 0.3
## Si cerca attorno, in tante direzioni e a questi passi.
const WAYS: int = 48
const STEP: float = 0.3
## Dalla strada del primo colpo stanno lontani gli altri nemici.
const ASIDE: float = 1.5
## Il rimbalzo: a quanto dallo spazio di chi cammina sta il primo colpito, e da quanto lontano si tira.
const NEAR_ROCK: float = 0.02
const RUN: float = 3.0
const LONG_REACH: float = 1.3
const SAME_WAY: float = 0.001
## Un nemico fuori da ogni ricerca, finché non serve.
const AWAY := Vector2(0.0, 200.0)
const CROWD: int = 300
const SQUEEZED: float = 0.05
const QUESTIONS: int = 100
const SEED: int = 20261228
const TIMES: int = 200


## Un mostro, il nemico più vicino dietro una roccia e uno più lontano ma libero.
class Hidden:
	var from: Vector2
	var hidden: Vector2
	var clear: Vector2 = Vector2.INF


## La forma vera della mappa, che in più conta le domande esatte sui proiettili.
class Counter extends MapShape:
	var asked: int = 0

	func shot_end(from: Vector2, to: Vector2) -> Vector2:
		asked += 1
		return super(from, to)


static func run(test: CanyonGameTest) -> void:
	var shots: Projectiles = test.get_node(^"Main/Projectiles")
	var speed: float = shots._sim_speed
	var magnets: PackedVector2Array = shots._magnet_pos
	shots._sim_speed = 1.0
	shots._magnet_pos = PackedVector2Array()
	await CanyonChecksMoves.squad_alone(test, _all_checks.bind(shots))
	shots._active = 0
	shots._sim_speed = speed
	shots._magnet_pos = magnets
	test._empty_horde()


static func _all_checks(test: CanyonGameTest, squad: Squad, shape: MapShape, shots: Projectiles) -> void:
	seed(SEED)
	test._check("l'orda ha la mappa e la misura dei proiettili", test._horde.map_shape == shape
			and test._horde.projectile_config == shots.config)
	for line: String in SHOOTERS:
		_shooter_checks(test, squad, shape, shots, line)
	_bounce_check(test, squad, shape, shots)
	await _needle_check(test, squad, shape)
	_second_needle_check(test, squad, shape)
	_root_check(test, squad, shape)
	_crowd_checks(test, squad, shape)
	_plain_check(test, shape)
	_avoid_check(test, shape)
	_print_cost(test, shape)


# Colibrì, lemure e barracuda: con uno libero più lontano tirano a lui e lo feriscono; da solo, quello
# dietro la roccia prende lo stesso la mira.
static func _shooter_checks(test: CanyonGameTest, squad: Squad, shape: MapShape, shots: Projectiles, line: String) -> void:
	var horde: Horde = test._horde
	CanyonChecksMoves._give(squad, 0, line, [])
	var reach: float = squad.projectile_config.attack_range * squad._stat_multiplier(0, MonsterData.Stat.REACH)
	var hits: int = squad.monsters[0].base_attack_hits if squad.monsters[0].base_attack_kind == MonsterData.BaseAttack.BURST else 1
	var spots: Array[Hidden] = _hidden_spots(shape, reach)
	var chosen := PackedStringArray()
	var alone := PackedStringArray()
	for spot: Hidden in spots:
		CanyonChecksShots._place(horde, [spot.hidden, spot.clear])
		var fired: Array[Array] = _base_attack(squad, spot.from, hits)
		if fired.size() != hits or not fired.all(func(shot: Array) -> bool: return _goes_to(shot, spot.clear)):
			chosen.append("da %s: %s" % [spot.from, _told(fired, spot)])
		else:
			_fly(shots, fired[0])
			if horde._hp[0] < CanyonChecksShots.HP or horde._hp[1] >= CanyonChecksShots.HP:
				chosen.append("da %s: non ferisce chi è libero" % spot.from)
		_move(horde, [spot.hidden, AWAY])
		fired = _base_attack(squad, spot.from, hits)
		if fired.size() != hits or not fired.all(func(shot: Array) -> bool: return _goes_to(shot, spot.hidden)):
			alone.append("da %s: %s" % [spot.from, _told(fired, spot)])
	test._check("%s: col più vicino dietro una roccia tira a quello libero, e lo ferisce" % line,
			spots.size() > 1 and chosen.is_empty(), "%d posti %s" % [spots.size(), "; ".join(chosen)])
	test._check("%s: se c'è solo lui, tira lo stesso a lui" % line, spots.size() > 1 and alone.is_empty(),
			"%d posti %s" % [spots.size(), "; ".join(alone)])


# Il lemure colpisce un nemico accanto a una roccia: da lì il più vicino è dietro la pietra.
static func _bounce_check(test: CanyonGameTest, squad: Squad, shape: MapShape, shots: Projectiles) -> void:
	var horde: Horde = test._horde
	CanyonChecksMoves._give(squad, 0, "lemure", [])
	# Con la Portata di partenza un rimbalzo arriva a stento dietro una roccia: qui è cresciuta.
	squad._add_boost(0, 0, MonsterData.Stat.REACH, LONG_REACH, 1000.0, 1.0, 0)
	var bounce: float = squad.monsters[0].base_attack_range * squad._stat_multiplier(0, MonsterData.Stat.REACH)
	var tried: int = 0
	var wrong := PackedStringArray()
	for rock: MapObstacle in _rocks(shape):
		var done: bool = false
		for spot: Vector2 in _round(shape, rock, NEAR_ROCK):
			for k: int in WAYS:
				var from: Vector2 = spot + Vector2.from_angle(TAU * k / WAYS) * RUN
				if done or not shape.is_free(from, false) or not CanyonChecksShots._is_clear(shape, from, spot, OPEN):
					continue
				# Da solo: il colpo finisce dove rimbalzerebbe. Solo se è arrivato radente la roccia
				# c'è qualcuno di nascosto entro un rimbalzo.
				CanyonChecksShots._place(horde, [spot, AWAY, AWAY])
				var fired: Array[Array] = _base_attack(squad, from, 1)
				_fly(shots, fired[0])
				var at: Vector2 = shots._pos[0]
				if CanyonChecksShots._from_form(rock, at) > shape.rock_room - OFF_ROCK:
					continue
				var pair: Hidden = _pair(shape, at, at, bounce, bounce, Projectiles.BOUNCE_CLEARANCE, [from, spot])
				if pair == null:
					continue
				done = true
				tried += 1
				_move(horde, [spot, pair.hidden, pair.clear])
				_fly(shots, fired[0])
				if horde._hp[0] >= CanyonChecksShots.HP or horde._hp[1] < CanyonChecksShots.HP or horde._hp[2] >= CanyonChecksShots.HP:
					wrong.append("da %s in %s, poi %s o %s" % [from, at, pair.hidden, pair.clear])
	squad._boosts.clear()
	test._check("il rimbalzo del lemure va al più vicino che può colpire da dov'è", tried > 1 and wrong.is_empty(),
			"%d posti, rimbalzo %.2f %s" % [tried, bounce, "; ".join(wrong)])


# Needlestorm mirata proprio su chi sta dietro la roccia: lì attorno il più vicino è lui, ma dal
# mostro si colpisce solo l'altro. La mossa parte dalla coda del Focus.
static func _needle_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	var horde: Horde = test._horde
	CanyonChecksMoves._give(squad, 0, "colibri_vortice", [NEEDLESTORM])
	# Il raggio della ricerca: al lancio lo cambia l'Area del mostro.
	var near: float = NEEDLESTORM.radius * minf(squad._stat_multiplier(0, MonsterData.Stat.AREA), 1.0)
	var tried: int = 0
	var needles: int = 0
	var wrong := PackedStringArray()
	for spot: Hidden in _needle_spots(shape, near):
		tried += 1
		CanyonChecksShots._place(horde, [spot.hidden, spot.clear])
		await CanyonChecksMoves._stand(test, squad, 0, spot.from)
		var fired: Array[Array] = []
		var keep: Callable = _keeper(fired, true)
		squad.base_attack_fired.connect(keep)
		var done: CanyonChecksMoves.Burst = await CanyonChecksMoves._launch_from(test, squad, 0, spot.from, [[NEEDLESTORM, spot.hidden, spot.hidden]])
		_end_storms(squad, spot.from)
		squad.base_attack_fired.disconnect(keep)
		needles += fired.size()
		# Gli ultimi aghi partono tutti da qui; i primi da dove il mostro si era spostato nel frattempo.
		var here: Array[Array] = fired.filter(func(shot: Array) -> bool: return shot[0] == spot.from)
		if done.shots.size() != 1 or here.size() * 2 < NEEDLESTORM.hits or not here.all(func(shot: Array) -> bool: return _goes_to(shot, spot.clear)):
			wrong.append("da %s: %s" % [spot.from, _told(here, spot)])
	test._check("gli aghi di Needlestorm: chi è colpibile si giudica dal mostro, non da dove si cerca",
			tried > 1 and wrong.is_empty(), "%d posti, %d aghi %s" % [tried, needles, "; ".join(wrong)])


# Con la Forma del colpo singolo forte il secondo ago cerca attorno al primo bersaglio.
static func _second_needle_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	var horde: Horde = test._horde
	CanyonChecksMoves._give(squad, 0, "colibri_vortice", [NEEDLESTORM])
	var slot: int = CanyonChecksMoves._slot(squad, 0, NEEDLESTORM)
	var move: TechniqueData = NEEDLESTORM.duplicate()
	move.second_target = 0.5
	squad._techniques[slot] = move
	var tried: int = 0
	var wrong := PackedStringArray()
	for spot: Hidden in _needle_spots(shape, move.radius):
		# Il primo bersaglio è quello libero; il secondo, più lontano da lui di chi è nascosto.
		var second: Vector2 = Vector2.INF
		for k: int in WAYS:
			var p: Vector2 = spot.clear + Vector2.from_angle(TAU * k / WAYS) * (spot.clear.distance_to(spot.hidden) + FARTHER)
			if p.distance_to(spot.clear) < move.radius and shape.is_free(p, false) and CanyonChecksShots._is_clear(shape, spot.from, p, OPEN) \
					and absf(spot.from.direction_to(p).angle_to(spot.from.direction_to(spot.clear))) > 0.05:
				second = p
				break
		if not second.is_finite():
			continue
		tried += 1
		CanyonChecksShots._place(horde, [spot.hidden, spot.clear, second])
		var fired: Array[Array] = []
		var keep: Callable = _keeper(fired, true)
		squad.base_attack_fired.connect(keep)
		squad._start_storm(0, slot, move, spot.clear)
		_end_storms(squad, spot.from)
		squad.base_attack_fired.disconnect(keep)
		var right: bool = fired.size() == move.hits * 2
		for k: int in fired.size():
			right = right and _goes_to(fired[k], spot.clear if k % 2 == 0 else second)
		if not right:
			wrong.append("da %s: %s" % [spot.from, _told(fired, spot)])
	test._check("e anche il secondo ago", tried > 1 and wrong.is_empty(), "%d posti %s" % [tried, "; ".join(wrong)])


# La radice spunta sotto il bersaglio: la roccia in mezzo non la ferma, quindi non conta.
static func _root_check(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	CanyonChecksMoves._give(squad, 0, "talpa_geode", [])
	var reach: float = squad.monsters[0].base_attack_range * squad._stat_multiplier(0, MonsterData.Stat.REACH)
	var hit: Array[Vector2] = []
	var keep: Callable = func(_shape: TechniqueData.Shape, a: Vector2, _b: Vector2, _size: float, _attack: AttackInfo) -> void: hit.append(a)
	squad.base_area_attack_fired.connect(keep)
	var spots: Array[Hidden] = _hidden_spots(shape, reach)
	var right: int = 0
	for spot: Hidden in spots:
		CanyonChecksShots._place(test._horde, [spot.hidden, spot.clear])
		hit.clear()
		_base_attack(squad, spot.from, 1)
		right += int(hit == [spot.hidden])
	squad.base_area_attack_fired.disconnect(keep)
	test._check("la talpa sceglie ancora il più vicino, anche dietro una roccia", spots.size() > 1 and right == spots.size(),
			"%d su %d" % [right, spots.size()])


# Trecento a tiro, tutti dietro la parete.
static func _crowd_checks(test: CanyonGameTest, squad: Squad, shape: MapShape) -> void:
	var horde: Horde = test._horde
	CanyonChecksMoves._give(squad, 0, "colibri_vortice", [])
	var reach: float = squad.projectile_config.attack_range * squad._stat_multiplier(0, MonsterData.Stat.REACH)
	var spot: Hidden = _hidden_spots(shape, reach)[0]
	var crowd: Array[Vector2] = _behind(shape, spot, reach)
	CanyonChecksShots._place(horde, crowd)
	var counter: Counter = _counting(shape)
	horde.map_shape = counter
	var nearest: Vector2 = _nearest(horde, spot.from, reach, 0.0, null)
	var answer: Vector2 = horde.nearest_enemy_position(spot.from, reach, 0.0, null, false, spot.from)
	var asked: int = counter.asked
	var fired: Array[Array] = _base_attack(squad, spot.from, 1)
	var most: int = horde.config.shot_tests_most
	test._check("%d a tiro dietro la parete: una domanda fa al più %d conti esatti, e il colpo parte lo stesso" % [CROWD, most],
			crowd.size() == CROWD and asked > 0 and asked <= most and answer == nearest and fired.size() == 1 and _goes_to(fired[0], nearest),
			"%d nemici, %d conti" % [crowd.size(), asked])
	# Uno libero, prima ultimo di quelli a cui si chiede, poi il primo degli altri: quelli prima di lui
	# stanno tutti dove sta chi è nascosto, uno addosso all'altro.
	var found: Array[Vector2] = []
	for before: int in [most - 1, most]:
		var places: Array[Vector2] = [spot.clear]
		for i: int in before:
			places.append(spot.hidden + Vector2.from_angle(i) * SQUEEZED)
		CanyonChecksShots._place(horde, places)
		counter.asked = 0
		found.append(horde.nearest_enemy_position(spot.from, reach, 0.0, null, false, spot.from))
		asked = maxi(asked, counter.asked)
	horde.map_shape = shape
	test._check("si chiede ai %d più vicini, il più lontano di loro compreso, e non oltre" % most,
			found[0] == spot.clear and found[1] != spot.clear and found[1].is_finite() and asked == most, "%s, al più %d conti" % [found, asked])


# Senza dire da dove parte il colpo le risposte sono quelle di sempre, anche sulla mappa; senza la
# mappa lo sono anche dicendolo.
static func _plain_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var dice := RandomNumberGenerator.new()
	dice.seed = SEED
	var spot: Hidden = _hidden_spots(shape, INF)[0]
	var places: Array[Vector2] = []
	for i: int in CROWD:
		places.append(spot.from + Vector2.from_angle(dice.randf() * TAU) * 14.0 * sqrt(dice.randf()))
	CanyonChecksShots._place(horde, places)
	for i: int in range(0, CROWD, 3):
		horde._mark[i] = horde._type_index[CORRUPTION]
	var counter: Counter = _counting(shape)
	var same: int = 0
	var blind: int = 0
	var differ: int = 0
	for k: int in QUESTIONS:
		var from: Vector2 = spot.from + Vector2.from_angle(dice.randf() * TAU) * 6.0 * dice.randf()
		var most: float = dice.randf_range(0.5, 12.0)
		var least: float = [0.0, 0.7, 2.0][k % 3]
		var avoid: TypeData = CORRUPTION if k % 2 == 1 else null
		var wanted: Vector2 = _nearest(horde, from, most, least, avoid)
		horde.map_shape = counter
		same += int(horde.nearest_enemy_position(from, most, least, avoid) == wanted)
		differ += int(counter.asked == 0 and horde.nearest_enemy_position(from, most, least, avoid, false, from) != wanted)
		counter.asked = 0
		horde.map_shape = null
		blind += int(horde.nearest_enemy_position(from, most, least, avoid, false, from) == wanted)
	horde.map_shape = shape
	horde._mark.fill(0)
	test._check("senza dire da dove parte il colpo, o senza mappa, %d domande a caso rispondono come sempre" % QUESTIONS,
			same == QUESTIONS and blind == QUESTIONS and differ > 0, "%d, %d; dicendolo sulla mappa ne cambiano %d" % [same, blind, differ])


# Chi evita un segno: fra i colpibili prima chi non ce l'ha, poi gli altri, e in fondo chi non si colpisce.
static func _avoid_check(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var tried: int = 0
	var wrong := PackedStringArray()
	for spot: Hidden in _hidden_spots(shape, 9.0):
		# Il segnato è libero e più vicino del pulito libero; il più vicino di tutti è pulito e nascosto.
		var marked: Vector2 = spot.from.move_toward(spot.clear, spot.from.distance_to(spot.hidden) + FARTHER * 0.5)
		if not shape.is_free(marked, false):
			continue
		tried += 1
		CanyonChecksShots._place(horde, [spot.hidden, marked, spot.clear])
		horde._mark[1] = horde._type_index[CORRUPTION]
		var both: Vector2 = horde.nearest_enemy_position(spot.from, 10.0, 0.0, CORRUPTION, false, spot.from)
		horde._pos[2] = AWAY
		var dirty: Vector2 = horde.nearest_enemy_position(spot.from, 10.0, 0.0, CORRUPTION, false, spot.from)
		horde._pos[1] = AWAY
		var none: Vector2 = horde.nearest_enemy_position(spot.from, 10.0, 0.0, CORRUPTION, false, spot.from)
		horde._mark[1] = 0
		if both != spot.clear or dirty != marked or none != spot.hidden:
			wrong.append("da %s: %s, %s, %s" % [spot.from, both, dirty, none])
	test._check("chi evita un segno: fra i colpibili prima chi non ce l'ha", tried > 1 and wrong.is_empty(),
			"%d posti %s" % [tried, "; ".join(wrong)])


# Quanto costa una domanda, coi 300 dietro la parete e con uno libero più vicino di loro. Si stampa e basta.
static func _print_cost(test: CanyonGameTest, shape: MapShape) -> void:
	var horde: Horde = test._horde
	var reach: float = 9.0
	var spot: Hidden = _hidden_spots(shape, reach)[0]
	var crowd: Array[Vector2] = _behind(shape, spot, reach)
	var near: Vector2 = spot.from.move_toward(spot.clear, spot.from.distance_to(spot.hidden) * 0.4)
	var counter: Counter = _counting(shape)
	for ordinary: bool in [false, true]:
		if ordinary:
			crowd[-1] = near
		CanyonChecksShots._place(horde, crowd)
		horde.map_shape = counter
		counter.asked = 0
		horde.nearest_enemy_position(spot.from, reach, 0.0, null, false, spot.from)
		horde.map_shape = shape
		var took: Array[PackedFloat64Array] = [PackedFloat64Array(), PackedFloat64Array()]
		for k: int in TIMES:
			for told: int in 2:
				var began: int = Time.get_ticks_usec()
				horde.nearest_enemy_position(spot.from, reach, 0.0, null, false, spot.from if told == 1 else Vector2.INF)
				took[told].append(Time.get_ticks_usec() - began)
		for list: PackedFloat64Array in took:
			list.sort()
		print("     costo di una domanda con %d nemici, %s: %.0f us senza dire da dove parte il colpo, %.0f us dicendolo (mediane), %d conti esatti"
				% [crowd.size(), "il più vicino libero" if ordinary else "tutti dietro la parete", took[0][TIMES / 2], took[1][TIMES / 2], counter.asked])


# --- Aiuti ------------------------------------------------------------------------

# Contro ogni roccia, dalla più lunga (la parete): un mostro da una parte, un nemico proprio dietro,
# e uno più lontano ma libero, entro reach.
static func _hidden_spots(shape: MapShape, reach: float) -> Array[Hidden]:
	var spots: Array[Hidden] = []
	for rock: MapObstacle in _rocks(shape):
		var line: CanyonChecksShots.Crossing = CanyonChecksShots._across(shape, rock)
		if line == null:
			continue
		var spot := Hidden.new()
		var middle: Vector2 = line.from + line.way * (rock.radius + CanyonChecksShots.BEFORE)
		var off: float = rock.radius + shape.rock_room + OFF_ROCK
		spot.from = middle - line.way * off
		spot.hidden = middle + line.way * off
		var apart: float = spot.from.distance_to(spot.hidden) + FARTHER
		if not shape.is_free(spot.from, false) or not shape.is_free(spot.hidden, false):
			continue
		for k: int in WAYS:
			var p: Vector2 = spot.from - line.way.rotated(TAU * k / WAYS) * apart
			if apart < reach and shape.is_free(p, false) and CanyonChecksShots._is_clear(shape, spot.from, p, OPEN):
				spot.clear = p
				spots.append(spot)
				break
	return spots


# Un nascosto e un libero, visti da `eye`, dove il nascosto è il più vicino a `center` (entro `wide` da
# lì, oltre `least`) ed entrambi entro `reach` da `eye`; lontani dalla strada `road`. Vuoto se non c'è.
static func _pair(shape: MapShape, eye: Vector2, center: Vector2, wide: float, reach: float, least: float, road: Array[Vector2]) -> Hidden:
	var hidden: Array[Vector2] = []
	var clear: Array[Vector2] = []
	var far: float = least + STEP
	while far < wide - 0.05:
		for k: int in WAYS:
			var p: Vector2 = center + Vector2.from_angle(TAU * k / WAYS) * far
			if p.distance_to(eye) >= reach - 0.05 or not shape.is_free(p, false) \
					or (not road.is_empty() and Geometry2D.get_closest_point_to_segment(p, road[0], road[1]).distance_to(p) < ASIDE):
				continue
			if CanyonChecksShots._is_clear(shape, eye, p, OPEN):
				clear.append(p)
			elif not CanyonChecksShots._is_clear(shape, eye, p, DEEP):
				hidden.append(p)
		far += STEP * 0.5
	for a: Vector2 in hidden:
		for b: Vector2 in clear:
			if b.distance_to(center) > a.distance_to(center) + 0.1:
				var pair := Hidden.new()
				pair.from = eye
				pair.hidden = a
				pair.clear = b
				return pair
	return null


# Per Needlestorm: la tempesta si mira sul nascosto, e il libero gli sta accanto, entro near.
static func _needle_spots(shape: MapShape, near: float) -> Array[Hidden]:
	var spots: Array[Hidden] = []
	for rock: MapObstacle in _rocks(shape):
		var points: PackedVector2Array = _round(shape, rock, OFF_ROCK)
		var found: Hidden = null
		for from: Vector2 in points:
			for hidden: Vector2 in points:
				if found != null or from.distance_to(hidden) > NEEDLESTORM.attack_range or CanyonChecksShots._is_clear(shape, from, hidden, DEEP):
					continue
				found = _pair(shape, from, hidden, near, NEEDLESTORM.attack_range, 0.0, [])
				if found != null:
					found.hidden = hidden
					spots.append(found)
	return spots


static func _rocks(shape: MapShape) -> Array[MapObstacle]:
	var rocks: Array[MapObstacle] = shape.obstacles.filter(func(obstacle: MapObstacle) -> bool: return obstacle.kind == MapObstacle.Kind.ROCK)
	rocks.sort_custom(func(a: MapObstacle, b: MapObstacle) -> bool: return a.points.size() > b.points.size())
	return rocks


# Punti liberi attorno ai capi di una roccia, a `off` da dove ci si ferma camminando.
static func _round(shape: MapShape, rock: MapObstacle, off: float) -> PackedVector2Array:
	var spots := PackedVector2Array()
	for end: Vector2 in [rock.points[0], rock.points[-1]]:
		for k: int in WAYS / 3:
			var p: Vector2 = end + Vector2.from_angle(TAU * k * 3 / WAYS) * (rock.radius + shape.rock_room + off)
			if shape.is_free(p, false):
				spots.append(p)
	return spots


# CROWD punti a tiro di chi spara, tutti dietro la roccia.
static func _behind(shape: MapShape, spot: Hidden, reach: float) -> Array[Vector2]:
	var dice := RandomNumberGenerator.new()
	dice.seed = SEED
	var places: Array[Vector2] = []
	while places.size() < CROWD:
		var p: Vector2 = spot.from + Vector2.from_angle(dice.randf() * TAU) * reach * sqrt(dice.randf())
		if shape.is_free(p, false) and p.distance_to(spot.from) < reach - 0.01 and not CanyonChecksShots._is_clear(shape, spot.from, p, DEEP):
			places.append(p)
	return places


# L'attacco base vero del mostro 0, da un punto: i suoi primi `hits` colpi ([origine, direzione, ...],
# come li manda il segnale).
static func _base_attack(squad: Squad, from: Vector2, hits: int) -> Array[Array]:
	var fired: Array[Array] = []
	var keep: Callable = _keeper(fired, false)
	squad.base_attack_fired.connect(keep)
	squad._attack_timer[0] = 0.0
	squad._hits_left[0] = 0
	var data: MonsterData = squad.monsters[0]
	squad._update_base_attack(0, data, from, 0.0)
	for k: int in hits - 1:
		squad._update_base_attack(0, data, from, squad._hit_gap(0, data) + 0.001)
	squad._hits_left[0] = 0
	squad.base_attack_fired.disconnect(keep)
	return fired


# Segna i colpi partiti: di una mossa (gli aghi) o dell'attacco base.
static func _keeper(fired: Array[Array], of_move: bool) -> Callable:
	return func(origin: Vector2, direction: Vector2, attack: AttackInfo, homing: bool, reach: float, bounces: int, bounce_range: float) -> void:
		if (attack.technique != null) == of_move:
			fired.append([origin, direction, attack, homing, reach, bounces, bounce_range])


# Le tempeste vanno avanti fino in fondo, col mostro fermo in un punto.
static func _end_storms(squad: Squad, from: Vector2) -> void:
	squad._world_positions[0] = from
	while not squad._storms.is_empty():
		squad._update_storms(FRAME)


static func _goes_to(shot: Array, target: Vector2) -> bool:
	return absf((shot[1] as Vector2).angle_to((shot[0] as Vector2).direction_to(target))) < SAME_WAY


static func _told(fired: Array[Array], spot: Hidden) -> String:
	var hidden: int = fired.filter(func(shot: Array) -> bool: return _goes_to(shot, spot.hidden)).size()
	return "%d colpi, %d al nascosto" % [fired.size(), hidden]


# Fa volare un colpo solo, fino in fondo.
static func _fly(shots: Projectiles, shot: Array) -> void:
	shots._active = 0
	shots.on_base_attack_fired.callv(shot)
	for k: int in MOST_FRAMES:
		if shots._active == 0:
			return
		shots._process(FRAME)


# Sposta i nemici che ci sono già, sani: restano gli stessi, quindi grossi uguale.
static func _move(horde: Horde, places: Array[Vector2]) -> void:
	horde._grid.clear()
	for i: int in places.size():
		horde._pos[i] = places[i]
		horde._hp[i] = CanyonChecksShots.HP
		horde._cell[i] = horde._grid.cell_of(places[i])
		horde._grid.next[i] = horde._grid.head[horde._cell[i]]
		horde._grid.head[horde._cell[i]] = i


# La risposta di sempre, rifatta qui: il più vicino, e con un segno da evitare il più vicino senza.
static func _nearest(horde: Horde, from: Vector2, most: float, least: float, avoid: TypeData) -> Vector2:
	var best := Vector2.INF
	var clean := Vector2.INF
	for i: int in horde._count:
		var far: float = horde._pos[i].distance_squared_to(from)
		if far >= most * most or far < least * least:
			continue
		if far < best.distance_squared_to(from):
			best = horde._pos[i]
		if avoid != null and horde._mark[i] != horde._type_index[avoid] and far < clean.distance_squared_to(from):
			clean = horde._pos[i]
	return clean if clean.is_finite() else best


static func _counting(shape: MapShape) -> Counter:
	var counter := Counter.new()
	for property: Dictionary in shape.get_property_list():
		if property["usage"] & PROPERTY_USAGE_STORAGE and property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			counter.set(property["name"], shape.get(property["name"]))
	return counter
