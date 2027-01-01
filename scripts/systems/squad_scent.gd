class_name SquadScent
extends RefCounted
## L'odore della formica corazzata (GaugeData.Fill.SCENT): la preda che ha scelto (la tiene l'orda,
## HordeScent), i compagni che le vanno addosso, quanto odore c'è. Follow the Leader li fa correre lì
## tutti, Crunch Time la chiude. Con lei la passiva Nessuno resta indietro. È un pezzo della Squadra: i
## segnali sono i suoi.

const Effect := PassiveData.Effect
## Quanto vicino al domatore porta chi è a terra, e quanto vicino gli va per prenderlo.
const HOME: float = 1.1
const GRAB: float = 0.9
## Follow the Leader: a che parte della sua portata si ferma chi tira da lontano, e quanto al più.
const STAND: float = 0.6
const STAND_MOST: float = 4.0
const STAND_LEAST: float = 1.1
const RUN: float = 1.6

class Rally:
	var left: float = 0.0
	var haste: float = 0.0
	var worth: float = 1.0

var _squad: Squad
## La preda di ogni formica (INF = nessuna), quanto è alta, e chi va per primo.
var _prey: Dictionary[int, Vector2] = {}
var _tall: Dictionary[int, float] = {}
var _rallies: Dictionary[int, Rally] = {}
## Crunch Time: con quanto odore parte la prossima, se finisce questa.
var _head_start: Dictionary[int, int] = {}
## Nessuno resta indietro: chi sta portando ognuna, e fra quanto può rifarlo.
var _dragging: Dictionary[int, int] = {}
var _rest: Dictionary[int, float] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func reset(m: int = -1) -> void:
	for memory: Dictionary in [_prey, _tall, _rallies, _head_start, _dragging, _rest]:
		if m == -1:
			memory.clear()
		else:
			memory.erase(m)
	if m >= 0:
		_squad.scent_lost.emit(m)


func _gauge(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.SCENT else null


func _awake(m: int) -> bool:
	return _gauge(m) != null and not _squad._is_out(m) and not _squad._is_down(m) and _squad._arriving[m] == 0


## Dov'è la preda del mostro m (INF = non ne ha).
func prey_of(m: int) -> Vector2:
	return _prey.get(m, Vector2.INF)


func advance(sim_delta: float) -> void:
	for m: int in _squad.monsters.size():
		if _gauge(m) == null:
			continue
		if not _awake(m):
			if _prey.has(m):
				reset(m)
				_squad._gauges._put(m, 0.0)
			continue
		var gauge: GaugeData = _gauge(m)
		_squad.scent_followed.emit(m, _squad._world_positions[m], gauge.radius, gauge.reach, gauge.hold_seconds, _squad._gauges.value(m), _squad._stat_multiplier(m, MonsterData.Stat.POWER), sim_delta)
		if _rallies.has(m):
			_rallies[m].left -= sim_delta
			if _rallies[m].left <= 0.0:
				_rallies.erase(m)
		_advance_drag(m, sim_delta)
	for slot: int in _squad._techniques.size():
		var move: TechniqueData = _squad._techniques[slot]
		if move.seeks_prey:
			move.eye_at = prey_of(_squad._technique_owner[slot])


## L'orda dice dov'è la preda di m; fresh = è un'altra: l'odore riparte.
func told(m: int, at: Vector2, tall: float, fresh: bool) -> void:
	if fresh and _prey.has(m) and _gauge(m) != null:
		_squad._gauges._put(m, float(_head_start.get(m, 0)))
	if fresh:
		_head_start.erase(m)
	_prey[m] = at
	_tall[m] = tall


## Un compagno ha colpito la preda di m.
func struck(m: int, _source: int) -> void:
	if _awake(m):
		_squad._gauges.rise(m, _rallies[m].worth if _rallies.has(m) else 1.0)


## La preda di m è caduta, per mano di source con quella mossa.
func fell(m: int, source: int, technique: TechniqueData) -> void:
	if not _awake(m):
		return
	var start: int = technique.prey_head_start if source == m and technique != null else 0
	_head_start[m] = start
	_prey[m] = Vector2.INF
	_squad._gauges._put(m, float(start))


# --- I compagni ---------------------------------------------------------------

## Chi colpisce per primo un mostro che è in origin e arriva fino a reach (INF = chi vuole).
func target_for(data: MonsterData, origin: Vector2, reach: float) -> Vector2:
	var best: Vector2 = Vector2.INF
	for m: int in _prey:
		var at: Vector2 = _prey[m]
		if not at.is_finite() or at.distance_to(origin) > reach or best.is_finite() and best.distance_to(origin) <= at.distance_to(origin):
			continue
		if data.base_attack_kind in Squad.SHOT_KINDS and _squad.map_shape != null and _squad.map_shape.shot_end(origin, at).distance_to(at) > 0.6:
			continue
		best = at
	return best


## Quanto più in fretta attacca il mostro i.
func hurry() -> float:
	var most: float = 1.0
	for m: int in _rallies:
		most = maxf(most, 1.0 + _rallies[m].haste)
	return most


## Follow the Leader: tutti addosso alla preda di m.
func launched(m: int, move: TechniqueData, a: Vector2) -> void:
	if move.effect != TechniqueData.Effect.RALLY:
		return
	var rally: Rally = Rally.new()
	rally.left = move.duration
	rally.haste = move.rally_haste
	rally.worth = move.rally_worth
	_rallies[m] = rally
	_squad.prey_pointed.emit(m, a, move.radius, move.duration)
	_squad.deed_done.emit(&"RALLIES", 1, m)


# La preda verso cui correre tutti (INF = nessuna).
func _called_to() -> Vector2:
	for m: int in _rallies:
		if prey_of(m).is_finite():
			return prey_of(m)
	return Vector2.INF


## Se il mostro i va dove dice la formica, o sta portando via qualcuno, o va a cogliere un fiore.
func holds(i: int) -> bool:
	if i == _squad._ridden:
		return false
	return _dragging.has(i) or _called_to().is_finite() or _petal_for(i).is_finite()


func offset_of(i: int, data: MonsterData, sim_delta: float) -> Vector2:
	if _dragging.has(i):
		return _drag(i, sim_delta)
	var goal: Vector2 = _called_to()
	var run: float = RUN
	if goal.is_finite():
		var stand: float = clampf(data.base_attack_range * STAND, STAND_LEAST, STAND_MOST)
		var turn: float = TAU * _squad._place_of(i) / maxi(_squad._field_size(), 1) + 0.6
		var side: Vector2 = _squad._world_positions[i] - goal
		if side.length() <= stand + 0.4 and side.length() >= stand * 0.5:
			return _squad._offsets[i]
		goal += Vector2.from_angle(turn) * stand
	else:
		goal = _petal_for(i)
		run = 1.0
	return _squad._offsets[i].move_toward(goal - _squad._tamer_pos, _squad._move_speed(i) * run * sim_delta)


# --- I fiori di Full Bloom ----------------------------------------------------

## Dove sono i fiori da cogliere (lo dice il combattimento).
var petals: PackedVector2Array = PackedVector2Array()
## Un mostro ferito va da solo ai fiori più vicini di così.
const PETAL_REACH: float = 7.0


func _petal_for(i: int) -> Vector2:
	if petals.is_empty() or i >= _squad._life_shares.size() or _squad._life_shares[i] >= 0.995:
		return Vector2.INF
	var best: Vector2 = Vector2.INF
	for at: Vector2 in petals:
		var gap: float = at.distance_to(_squad._world_positions[i])
		if gap <= PETAL_REACH and (not best.is_finite() or gap < best.distance_to(_squad._world_positions[i])):
			best = at
	return best


# --- Nessuno resta indietro ---------------------------------------------------

func _advance_drag(m: int, sim_delta: float) -> void:
	_rest[m] = maxf(_rest.get(m, 0.0) - sim_delta, 0.0)
	var passive: PassiveData = _squad._inborn.with(m, Effect.NO_ONE_LEFT)
	if _dragging.has(m):
		var mate: int = _dragging[m]
		if passive == null or m == _squad._ridden or _squad._held[m] == 1 or _squad._is_out(mate) or not _squad._is_down(mate) or _squad._down_at[mate].distance_to(_squad._tamer_pos) <= HOME:
			_dragging.erase(m)
			_rest[m] = passive.interval if passive != null else 0.0
		return
	if passive == null or _rest[m] > 0.0 or m == _squad._ridden or _squad._held[m] == 1:
		return
	for mate: int in _squad.monsters.size():
		if mate != m and not _squad._is_out(mate) and _squad._is_down(mate) and _squad._down_at[mate].distance_to(_squad._tamer_pos) > HOME * 1.5:
			_dragging[m] = mate
			return


func _drag(m: int, sim_delta: float) -> Vector2:
	var mate: int = _dragging[m]
	var passive: PassiveData = _squad._inborn.with(m, Effect.NO_ONE_LEFT)
	var at: Vector2 = _squad._world_positions[m]
	var gap: float = at.distance_to(_squad._down_at[mate])
	var step: float = passive.speed * sim_delta
	if gap > GRAB * 1.6:
		# Prima lo va a prendere, di corsa.
		return at.move_toward(_squad._down_at[mate], step * 2.0) - _squad._tamer_pos
	at = at.move_toward(_squad._tamer_pos, step)
	_squad._down_at[mate] = _squad._free_place(_squad._down_at[mate].move_toward(at, maxf(_squad._down_at[mate].distance_to(at) - GRAB, 0.0)), false)
	return at - _squad._tamer_pos


## Chi sta portando via il mostro m (-1 = nessuno), per le prove.
func carried_by(m: int) -> int:
	return _dragging.get(m, -1)


## I segni sopra le prede: [dove, quanto in alto, quanto odore c'è].
func marks() -> Array[Array]:
	var out: Array[Array] = []
	for m: int in _prey:
		if _prey[m].is_finite():
			out.append([_prey[m], _tall.get(m, 1.0) + 0.45, _squad._gauges.share(m)])
	return out
