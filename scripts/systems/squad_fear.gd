class_name SquadFear
extends RefCounted
## La paura del pesce palla (GaugeData.Fill.FEAR): quando lo spaventano si gonfia, e cresce davvero.
## Puff Up lo gonfia apposta, Hot Air lo sgonfia facendolo rimbalzare (dove sta lo dice l'orda,
## HordeBalloon). Con lei le passive Boccone indigesto e Fino a scoppiare. È un pezzo della Squadra: i
## segnali sono i suoi. Quanta ne ha lo tiene SquadGauges.

const Effect := PassiveData.Effect
## Se l'orda non risponde, il volo finisce comunque.
const LOST_FLIGHT: float = 5.5

var _squad: Squad
## Fra quanto perde un grado, e per quanto Puff Up lo tiene gonfio.
var _calm: Dictionary[int, float] = {}
var _puffed: Dictionary[int, float] = {}
## Quando può spaventarsi ancora perché colpiscono il domatore.
var _wait: Dictionary[int, float] = {}
## Chi sta rimbalzando: dove, quanto è sollevato, da quanto.
var _flying: Dictionary[int, Vector4] = {}
## Quanto è gonfio il disegno adesso.
var _shown: Dictionary[int, float] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func reset(m: int = -1) -> void:
	for memory: Dictionary in [_calm, _puffed, _wait, _shown]:
		if m == -1:
			memory.clear()
		else:
			memory.erase(m)
	if m == -1:
		for other: int in _flying.keys():
			_stop(other)
	else:
		_stop(m)


func _gauge(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.FEAR else null


func _awake(m: int) -> bool:
	return _gauge(m) != null and not _squad._is_out(m) and not _squad._is_down(m) and _squad._arriving[m] == 0


# --- Gli spaventi -------------------------------------------------------------

## Il domatore è stato colpito, da qualcuno in from (INF = non si sa).
func tamer_hit(from: Vector2) -> void:
	for m: int in _squad.monsters.size():
		if _awake(m) and _wait.get(m, 0.0) <= 0.0:
			_wait[m] = _gauge(m).scare_each
			_scare(m, 1.0, from)


## Un élite in at sta per attaccare.
func elite_loads(at: Vector2) -> void:
	for m: int in _squad.monsters.size():
		if _awake(m) and at.distance_to(_squad._world_positions[m]) <= _gauge(m).radius:
			_scare(m, _gauge(m).elite_scare, at)


func _scare(m: int, amount: float, from: Vector2) -> void:
	var gauge: GaugeData = _gauge(m)
	_calm[m] = gauge.hold_seconds + gauge.seconds_each
	if _squad._gauges.is_full(m) and _bursts(m, from):
		return
	_squad._gauges.rise(m, amount)


## Boccone indigesto: l'élite che ha colpito il mostro m resta stordito, e lui si sgonfia.
func struck(m: int, elite: int) -> void:
	if not _awake(m) or elite < 0:
		return
	var bite: PassiveData = _squad._inborn.with(m, Effect.INDIGESTIBLE)
	if bite == null or floorf(_squad._gauges.value(m) + 0.001) < bite.count:
		return
	_squad.elite_dazed.emit(elite, bite.seconds * _squad._stat_multiplier(m, MonsterData.Stat.AFFINITY))
	_squad._gauges._put(m, 0.0)
	_puffed.erase(m)


# Fino a scoppiare: già gonfio al massimo, parte da solo verso chi l'ha spaventato.
func _bursts(m: int, from: Vector2) -> bool:
	if _squad._inborn.with(m, Effect.BURSTING) == null or _flying.has(m) or _squad._held[m] == 1 or m == _squad._ridden or _squad.horde == null:
		return false
	var at: Vector2 = _squad._world_positions[m]
	var foe: Vector2 = from if from.is_finite() and from.distance_to(at) > 0.1 else _squad.horde.nearest_enemy_position(at, 14.0)
	if not foe.is_finite():
		return false
	return _squad.launch_gift(m, TechniqueData.Effect.BALLOON, at, at + at.direction_to(foe))


# --- Le mosse -----------------------------------------------------------------

## La mossa move del mostro m sta partendo: cosa cambia per questo lancio.
func lend(m: int, move: TechniqueData, before: Dictionary) -> void:
	if move.swell_seconds > 0.0:
		before["knockback_distance"] = move.knockback_distance
		move.knockback_distance *= push_share(m, move, _squad._gauges.value(m))
	if move.effect == TechniqueData.Effect.BALLOON:
		before["bounces"] = move.bounces
		move.bounces = bounces(move, _squad._gauges.value(m) if _gauge(m) != null else 0.0)


## Puff Up: più era sgonfio, più spinge.
func push_share(m: int, move: TechniqueData, held: float) -> float:
	var most: float = _squad._gauges.usual(m)
	return lerpf(1.0, move.swell_least, clampf(held / most, 0.0, 1.0)) if most > 0.0 else 1.0


static func bounces(move: TechniqueData, held: float) -> int:
	return move.bounces + move.bounces_each * floori(held + 0.001)


## La mossa è partita (la riserva è già stata spesa).
func launched(m: int, move: TechniqueData) -> void:
	if move.swell_seconds > 0.0 and _gauge(m) != null:
		_puffed[m] = move.swell_seconds
		_calm[m] = _gauge(m).seconds_each
		_squad._gauges.rise(m, _squad._gauges.usual(m))


## Il mostro m comincia a rimbalzare da from.
func take_off(m: int, from: Vector2) -> void:
	_puffed.erase(m)
	_flying[m] = Vector4(from.x, from.y, 0.0, 0.0)
	_squad._held[m] = 1


func is_flying(m: int) -> bool:
	return _flying.has(m)


func place_of(m: int) -> Vector2:
	return Vector2(_flying[m].x, _flying[m].y)


func lift_of(m: int) -> float:
	return _flying[m].z


func moved(m: int, at: Vector2, lift: float) -> void:
	if _flying.has(m):
		_flying[m] = Vector4(at.x, at.y, lift, _flying[m].w)


func ended(m: int, at: Vector2) -> void:
	if not _flying.has(m):
		return
	_flying.erase(m)
	_land(m, at)


func _land(m: int, at: Vector2) -> void:
	_squad._hold_position[m] = _squad._free_place(at, _squad._floats(m))
	_squad._offsets[m] = _squad._hold_position[m] - _squad._tamer_pos
	_squad._leap_lift[m] = 0.0
	_squad._held[m] = 1 if _squad._queued_count(m) > 0 else 0


func _stop(m: int) -> void:
	if _flying.has(m):
		var at: Vector2 = place_of(m)
		_flying.erase(m)
		_squad.balloon_stopped.emit(m)
		_land(m, at)


func advance(sim_delta: float) -> void:
	for m: int in _flying.keys():
		_flying[m].w += sim_delta
		if _flying[m].w > LOST_FLIGHT:
			_stop(m)
	for m: int in _wait.keys():
		_wait[m] -= sim_delta
	for m: int in _squad.monsters.size():
		if not _awake(m):
			continue
		var target: float = _squad._gauges.share(m)
		_shown[m] = lerpf(_shown.get(m, 0.0), target, 1.0 - exp(-9.0 * sim_delta))
		if _puffed.has(m):
			_puffed[m] -= sim_delta
			if _puffed[m] <= 0.0:
				_puffed.erase(m)
			continue
		if _squad._gauges.value(m) <= 0.0:
			continue
		_calm[m] = _calm.get(m, _gauge(m).seconds_each) - sim_delta
		if _calm[m] <= 0.0:
			_calm[m] = _gauge(m).seconds_each
			_squad._gauges.gain(m, -1.0)


## Quanto è più grosso il disegno del mostro m, e quanto va più piano.
func swell(m: int) -> float:
	return 1.0 + _gauge(m).swells * _shown.get(m, 0.0) if _gauge(m) != null else 1.0


func pace(m: int) -> float:
	return maxf(1.0 - _gauge(m).weight_slow * _squad._gauges.value(m), 0.2) if _gauge(m) != null else 1.0
