class_name SquadSprint
extends RefCounted
## Il ghepardo (GaugeData.Fill.BREATH): corre finché ha fiato, poi si ferma ad ansimare. Hot Pursuit lo
## porta l'orda (HordeChase), di morso in morso; Burnout vale di più se è sfinito. Con lui le passive
## Sgambetto, Testimone e Gli rubano il pranzo. È un pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect
## Di quanto passa oltre il nemico che ha scelto, e quanto vicino a quel punto basta arrivare.
const BEYOND: float = 1.7
const THERE: float = 0.45
## Il prossimo è almeno così lontano da dov'è, se no girerebbe su sé stesso.
const NEXT_FROM: float = 1.6
## Senza nemici aspetta qui accanto al domatore, al passo.
const REST_AT: float = 2.4
const REST_PACE: float = 0.55
## Oltre questi secondi l'inseguimento è perso (l'orda non risponde più).
const LOST_CHASE: float = 14.0
## Quanto corre chi va a rubargli il pranzo, e per quanto.
const LUNCH_SPEED: float = 15.0
const LUNCH_SECONDS: float = 0.7

var _squad: Squad
## Dove sta correndo ognuno, nel mondo (INF = non c'è nessuno da rincorrere).
var _goal: Dictionary[int, Vector2] = {}
## Chi ansima: per quanto ancora, e dove si è fermato.
var _pant: Dictionary[int, float] = {}
var _pant_at: Dictionary[int, Vector2] = {}
## Chi insegue: dov'è adesso, e da quanto.
var _chase: Dictionary[int, Vector3] = {}
## Se in questo inseguimento qualcuno ha già mangiato, e chi ci sta correndo.
var _eaten: Dictionary[int, bool] = {}
var _lunch: Dictionary[int, Vector3] = {}
## Testimone: quello che chi esce lascia a chi entra: [chi, potenziamenti, secondi di fiato].
var _baton: Array = []
var _noted: Dictionary[int, String] = {}
var _told: Dictionary[int, bool] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.BREATH else null


## Il mostro m è a terra, è uscito, o non è più lui (-1 = tutti).
func reset(m: int = -1) -> void:
	for k: int in _chase.keys():
		if m == -1 or k == m:
			_stop(k)
	for memory: Dictionary in [_goal, _pant, _pant_at, _eaten, _lunch]:
		for k: int in memory.keys():
			if m == -1 or k == m:
				memory.erase(k)
	for k: int in _noted.keys():
		if m == -1 or k == m:
			_note(k, "")
	for k: int in _told.keys():
		if m == -1 or k == m:
			_told.erase(k)
			_squad.sprint_lost.emit(k)


func is_panting(m: int) -> bool:
	return _pant.has(m)


func is_chasing(m: int) -> bool:
	return _chase.has(m)


func place_of(m: int) -> Vector2:
	return Vector2(_chase[m].x, _chase[m].y)


## Quanto è alta la criniera: tutta col fiato pieno, niente quando ansima.
func glow_of(m: int) -> float:
	return 0.0 if gauge_of(m) == null or _pant.has(m) else _squad._gauges.share(m)


# --- Il fiato -----------------------------------------------------------------

func advance(sim_delta: float) -> void:
	for k: int in _lunch.keys():
		_lunch[k].z -= sim_delta
		if _lunch[k].z <= 0.0:
			_lunch.erase(k)
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		if not _squad._stands(m):
			if _squad._is_out(m) and sim_delta > 0.0:
				# In riserva riposa.
				_squad._gauges.rise(m, sim_delta * gauge.rest_speed)
			_tell(m, false)
			continue
		if _chase.has(m):
			_chase[m].z += sim_delta
			if _chase[m].z > LOST_CHASE:
				_stop(m)
				_run_out(m)
		elif _pant.has(m):
			_pant[m] -= sim_delta
			if _pant[m] <= 0.0:
				_recover(m, 1.0)
		elif _is_running(m):
			_squad._gauges.gain(m, -sim_delta)
			if _squad._gauges.value(m) <= 0.0:
				_run_out(m)
		elif m != _squad._ridden and _squad._held[m] == 0:
			_squad._gauges.rise(m, sim_delta * gauge.rest_speed)
		_note(m, "ansima %d s" % ceili(_pant[m]) if _pant.has(m) else "")
		_tell(m, true)


func _is_running(m: int) -> bool:
	return m != _squad._ridden and _squad._held[m] == 0 and _squad._gather_left <= 0.0 and (_goal.get(m, Vector2.INF) as Vector2).is_finite()


# Il fiato è finito: si ferma dov'è.
func _run_out(m: int) -> void:
	_squad._gauges._put(m, 0.0)
	_pant[m] = gauge_of(m).hold_seconds
	_pant_at[m] = _squad._world_positions[m]
	_goal.erase(m)
	_squad.deed_done.emit(&"BREATHLESS", 1, m)


# Non ansima più, e ha almeno questa parte del suo fiato.
func _recover(m: int, share: float) -> void:
	_pant.erase(m)
	_pant_at.erase(m)
	_squad._gauges._put(m, maxf(_squad._gauges.value(m), _squad._gauges.usual(m) * share))


func _note(m: int, words: String) -> void:
	if _noted.get(m, "") == words:
		return
	_noted[m] = words
	_squad.gauge_note_changed.emit(m, words)


# All'orda serve sapere dov'è, e se ha il fiato per uno sgambetto.
func _tell(m: int, here: bool) -> void:
	if _squad._inborn.with(m, Effect.TRIP_UP) == null or not here:
		if _told.erase(m):
			_squad.sprint_lost.emit(m)
		return
	_told[m] = true
	_squad.sprint_told.emit(m, _squad._world_positions[m], _squad._gauges.value(m) > 0.0 and not _pant.has(m) and not _chase.has(m))


# --- La corsa -----------------------------------------------------------------

## SPRINT: passa accanto a un nemico dopo l'altro, dentro la sua zona. Lo scostamento dal domatore.
func run(m: int, data: MonsterData, sim_delta: float) -> Vector2:
	var tamer: Vector2 = _squad._tamer_pos
	if _pant.has(m):
		return (_pant_at[m] as Vector2) - tamer
	var at: Vector2 = tamer + _squad._offsets[m]
	var goal: Vector2 = _goal.get(m, Vector2.INF)
	if not goal.is_finite() or at.distance_to(goal) <= THERE or not _is_inside(goal, data):
		goal = _next_goal(at, data)
		_goal[m] = goal
	if goal.is_finite():
		return at.move_toward(goal, _squad._move_speed(m) * sim_delta) - tamer
	var side: Vector2 = _squad._offsets[m]
	side = side.normalized() if side.length_squared() > 0.01 else Vector2.RIGHT
	return _squad._offsets[m].move_toward(side * REST_AT, _squad._move_speed(m) * REST_PACE * sim_delta)


func _is_inside(at: Vector2, data: MonsterData) -> bool:
	var offset: Vector2 = at - _squad._tamer_pos
	return _squad._clamp_to_field(offset, data.radius).distance_to(offset) < 0.6


# Oltre il prossimo nemico, il più vicino fra quelli che non ha già addosso.
func _next_goal(at: Vector2, data: MonsterData) -> Vector2:
	if _squad.horde == null:
		return Vector2.INF
	for least: float in [NEXT_FROM, 0.0] as Array[float]:
		var near: Vector2 = _squad.horde.nearest_enemy_position(at, INF, least)
		if not near.is_finite() or not _is_inside(near, data):
			# Quello più vicino a lui è fuori: guarda il più vicino al domatore.
			near = _squad.horde.nearest_enemy_position(_squad._tamer_pos, INF)
			if not near.is_finite() or not _is_inside(near, data):
				continue
		var way: Vector2 = at.direction_to(near) if at.distance_to(near) > 0.05 else Vector2.from_angle(randf() * TAU)
		return _squad._tamer_pos + _squad._clamp_to_field(near + way * BEYOND - _squad._tamer_pos, data.radius)
	return Vector2.INF


## Falcata: un morso a chi ha accanto, uno solo. Dove ha morso (INF = nessuno).
func bite(m: int, data: MonsterData, origin: Vector2, reach: float) -> Vector2:
	if _pant.has(m) or _chase.has(m):
		return Vector2.INF
	var foe: Vector2 = _squad._fruits.aim(m, data, origin, reach)
	if foe.is_finite() and not _squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, origin, foe, data.base_attack_radius):
		var attack: AttackInfo = _squad._base_attack(m, data)
		attack.single_target = true
		_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, foe, foe, data.base_attack_radius, attack)
	return foe


# --- Hot Pursuit --------------------------------------------------------------

## Quanti morsi dà la mossa con held di fiato.
static func bites(move: TechniqueData, held: float, most: float) -> int:
	return roundi(lerpf(move.chase_least, move.chase_most, clampf(held / maxf(most, 0.01), 0.0, 1.0)))


## La mossa move del mostro m sta partendo: quanti morsi darà questa volta.
func lend(m: int, move: TechniqueData, before: Dictionary) -> void:
	if move.effect == TechniqueData.Effect.CHASE:
		before["hits"] = move.hits
		move.hits = bites(move, _squad._gauges.value(m), _squad._gauges.usual(m)) if gauge_of(m) != null else move.chase_least


## Il mostro m parte all'inseguimento da from.
func take_off(m: int, from: Vector2) -> void:
	_pant.erase(m)
	_pant_at.erase(m)
	_eaten.erase(m)
	_goal.erase(m)
	_chase[m] = Vector3(from.x, from.y, 0.0)
	_squad._held[m] = 1


func moved(m: int, at: Vector2) -> void:
	if _chase.has(m):
		_chase[m] = Vector3(at.x, at.y, _chase[m].z)


func ended(m: int, at: Vector2) -> void:
	if not _chase.has(m):
		return
	_chase.erase(m)
	_land(m, at)
	if gauge_of(m) != null:
		_run_out(m)


func _land(m: int, at: Vector2) -> void:
	_squad._hold_position[m] = _squad._free_place(at, _squad._floats(m))
	_squad._world_positions[m] = _squad._hold_position[m]
	_squad._offsets[m] = _squad._hold_position[m] - _squad._tamer_pos
	_squad._held[m] = 1 if _squad._queued_count(m) > 0 else 0


func _stop(m: int) -> void:
	if _chase.has(m):
		var at: Vector2 = place_of(m)
		_chase.erase(m)
		_squad.chase_stopped.emit(m)
		_land(m, at)


## La mossa è partita: Burnout gli rende il fiato, e non ansima più.
func launched(m: int, move: TechniqueData) -> void:
	if move.refills_to > 0.0 and gauge_of(m) != null:
		_recover(m, move.refills_to)


## Una preda di m è caduta in at: con Gli rubano il pranzo il compagno più vicino mangia, una volta per
## inseguimento.
func felled(m: int, at: Vector2) -> void:
	var passive: PassiveData = _squad._inborn.with(m, Effect.STOLEN_LUNCH)
	if passive == null or _eaten.has(m):
		return
	var mate: int = -1
	for k: int in _squad.monsters.size():
		if k != m and _squad._stands(k) and (mate < 0 or _squad._world_positions[k].distance_to(at) < _squad._world_positions[mate].distance_to(at)):
			mate = k
	if mate < 0:
		return
	_eaten[m] = true
	_lunch[mate] = Vector3(at.x, at.y, LUNCH_SECONDS)
	_squad.reserve_healed.emit(mate, passive.heal_fraction)
	_squad._inborn.readies_longest(mate)
	_squad.technique_cooldowns_changed.emit(_squad._cooldown_left)


## Se il mostro i sta correndo a rubargli il pranzo.
func holds(i: int) -> bool:
	return _lunch.has(i) and i != _squad._ridden


func offset_of(i: int, sim_delta: float) -> Vector2:
	return _squad._offsets[i].move_toward(Vector2(_lunch[i].x, _lunch[i].y) - _squad._tamer_pos, LUNCH_SPEED * sim_delta)


# --- Testimone ----------------------------------------------------------------

## Il mostro m esce: se ha la passiva tiene da parte quello che ha addosso, per chi entra.
func leaves(m: int) -> void:
	if not _squad._inborn.has(m, Effect.HANDOVER) or _squad._is_down(m):
		return
	var carried: Array = _squad._boosts.filter(func(boost: Array) -> bool: return boost[0] == m).map(func(boost: Array) -> Array: return boost.duplicate())
	_baton = [m, carried, _squad._gauges.value(m) if gauge_of(m) != null else 0.0]


## Il mostro i è entrato al posto di chi è appena uscito.
func enters(i: int) -> void:
	if _baton.is_empty():
		return
	var from: int = _baton[0]
	var passive: PassiveData = _squad._passives[from]
	for boost: Array in _baton[1]:
		_squad._add_boost(i, boost[1], boost[2], boost[3], boost[4], boost[5], boost[6])
	if _baton[2] > 0.0 and passive != null:
		_squad._add_boost(i, -1, MonsterData.Stat.ATTACK_SPEED, passive.multiplier, _baton[2], 1.0, from)
	_squad.shield_handed.emit(from, i)
	_baton = []


## Il cambio è finito: se nessuno è entrato, quello che aveva addosso si perde.
func forget_baton() -> void:
	_baton = []
