class_name SquadPearl
extends RefCounted
## La perla del serpente delle correnti (GaugeData.Fill.PEARL): vola al mostro che usa una mossa, si carica a ogni
## passaggio, e la mossa dopo di chi ce l'ha solleva chi colpisce. Se un élite ferisce chi la tiene cade a terra. Con lei
## Pearls Before Swine, Come Full Circle, Sa di te, Al volo e Pioggia. È un pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect
const Move := TechniqueData.Effect
## In quanto vola da un mostro all'altro (solo da vedere: è già di chi la aspetta).
const FLIGHT: float = 0.45

class Pearl:
	## Chi ce l'ha, chi l'aveva prima (-1 = nessuno), da dove arriva e da quanto.
	var holder: int = -1
	var before: int = -1
	var from: Vector2 = Vector2.INF
	var flown: float = 1.0e6
	## Dov'è caduta (INF = non è a terra).
	var lying: Vector2 = Vector2.INF
	## È in mezzo ai nemici, o fa il giro: per quanto ancora non si vede sopra a chi ce l'ha.
	var away: float = 0.0

var _squad: Squad
var pearls: Dictionary[int, Pearl] = {}
# Chi era in campo un attimo fa: chi non c'era è appena entrato.
var _stood: Dictionary[int, bool] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.PEARL else null


func charge(m: int) -> int:
	return floori(_squad._gauges.value(m) + 0.001)


func reset(m: int = -1) -> void:
	for s: int in pearls.keys():
		if m == -1 or s == m:
			pearls.erase(s)
			_squad.sights.pearls.erase(s)
			_squad.sights.pearl_runs.erase(s)
		elif pearls[s].holder == m or pearls[s].before == m:
			pearls[s].before = -1
			pearls[s].holder = s


# --- Il tempo -----------------------------------------------------------------

func advance(sim_delta: float) -> void:
	var any: bool = false
	for s: int in _squad.monsters.size():
		if gauge_of(s) == null:
			continue
		any = true
		if not pearls.has(s):
			pearls[s] = Pearl.new()
			pearls[s].holder = s
		var pearl: Pearl = pearls[s]
		pearl.flown += sim_delta
		pearl.away = maxf(pearl.away - sim_delta, 0.0)
		if _squad._is_out(s):
			# Se la porta via, con tutta la carica.
			pearl.holder = s
			pearl.before = -1
			pearl.lying = Vector2.INF
			_squad.sights.pearls.erase(s)
			continue
		if pearl.lying.is_finite():
			if _squad._tamer_pos.distance_to(pearl.lying) <= gauge_of(s).radius:
				_fly(s, s, pearl.lying)
		elif not _squad._stands(pearl.holder):
			_lose(s, pearl.holder)
		_see(s, pearl)
	for s: int in _squad.sights.rains.keys():
		_squad.sights.rains[s] -= sim_delta
		if _squad.sights.rains[s] <= 0.0:
			_squad.sights.rains.erase(s)
	for slot: int in _squad._techniques.size():
		if _squad._techniques[slot].effect == Move.CIRCUIT:
			_squad._techniques[slot].circuit = ring_of(_squad._technique_owner[slot])
			_squad._techniques[slot].laps = 1 + (charge(_squad._technique_owner[slot]) if gauge_of(_squad._technique_owner[slot]) != null else 0)
	if not any:
		return
	_stood.clear()
	for m: int in _squad.monsters.size():
		if _squad._stands(m):
			_stood[m] = true


func _see(s: int, pearl: Pearl) -> void:
	if pearl.away > 0.0:
		_squad.sights.pearls.erase(s)
		return
	var to: Vector2 = pearl.lying if pearl.lying.is_finite() else _squad._world_positions[pearl.holder]
	var share: float = clampf(pearl.flown / FLIGHT, 0.0, 1.0)
	_squad.sights.pearls[s] = [-1 if pearl.lying.is_finite() else pearl.holder, pearl.from if share < 1.0 and pearl.from.is_finite() else to, to, share, charge(s), roundi(_squad._gauges.usual(s))]


# Chi la teneva è caduto o uscito: Al volo la prende un altro con tutta la carica, se no cade.
func _lose(s: int, holder: int) -> void:
	var at: Vector2 = _squad._world_positions[holder]
	var caught: PassiveData = _squad._inborn.with(s, Effect.ON_THE_FLY)
	if caught == null:
		drop(s, at)
		return
	var taker: int = -1
	var nearest: float = INF
	for m: int in _squad.monsters.size():
		if m == holder or not _squad._stands(m):
			continue
		# Chi è appena entrato al suo posto, o il più vicino.
		var gap: float = _squad._world_positions[m].distance_to(at) - (1.0e4 if _squad._is_out(holder) and not _stood.has(m) else 0.0)
		if gap < nearest:
			nearest = gap
			taker = m
	if taker < 0:
		drop(s, at)
		return
	pearls[s].before = holder
	_fly(s, taker, at)
	_squad.gust_wanted.emit(s, at, caught.radius, caught.bonus)
	SquadSights.note(_squad.sights.gusts, [at, caught.radius])


## La perla di s cade in at, e perde metà della carica.
func drop(s: int, at: Vector2) -> void:
	var pearl: Pearl = pearls[s]
	pearl.from = _squad._world_positions[pearl.holder]
	pearl.flown = 0.0
	pearl.lying = _squad._free_place(at, false)
	pearl.before = -1
	pearl.holder = s
	_squad._gauges._put(s, floorf(charge(s) * 0.5))


func _fly(s: int, to: int, from: Vector2) -> void:
	var pearl: Pearl = pearls[s]
	pearl.holder = to
	pearl.from = from
	pearl.flown = 0.0
	pearl.lying = Vector2.INF


## Un élite ha ferito m: se aveva la perla, gli cade.
func struck(m: int) -> void:
	for s: int in pearls:
		if pearls[s].holder == m and not pearls[s].lying.is_finite() and not _squad._is_out(s):
			drop(s, _squad._world_positions[m])


# --- Le mosse -----------------------------------------------------------------

## Quello che la mossa di m porta con sé se ha una perla.
func rides(m: int, rider: HordeRiders.Rider, move: TechniqueData) -> void:
	if move.effect == Move.PEARL_TOSS or move.effect == Move.CIRCUIT:
		return
	for s: int in pearls:
		if not _has(s, m):
			continue
		var count: int = charge(s) * gauge_of(s).lift_each
		if count > 0:
			rider.lifter = s
			rider.lifts = count
			rider.lift_seconds = gauge_of(s).hold_seconds * (_squad.stats_config.time_factor(_squad._stat_multiplier(s, MonsterData.Stat.AFFINITY)) if _squad._is_wide() else 1.0)
		if pearls[s].before >= 0 and _squad._inborn.has(s, Effect.KNOWS_YOU):
			rider.tastes_of = _squad.monsters[pearls[s].before].primary_type


func _has(s: int, m: int) -> bool:
	return pearls[s].holder == m and not pearls[s].lying.is_finite() and _squad._stands(s)


## Come Full Circle sta per partire: il giro, e quante volte.
func lend(m: int, move: TechniqueData) -> void:
	if move.effect == Move.CIRCUIT:
		move.circuit = ring_of(m)
		move.laps = 1 + (charge(m) if gauge_of(m) != null else 0)


## La mossa di m è partita: la perla vola da lui, e se è un altro si carica.
func launched(m: int, move: TechniqueData, a: Vector2) -> void:
	if gauge_of(m) != null and pearls.has(m):
		if move.effect == Move.PEARL_TOSS:
			# È lui che la butta: poi torna da chi l'aveva.
			if pearls[m].lying.is_finite():
				_fly(m, m, pearls[m].lying)
			pearls[m].away = move.duration
			pearls[m].from = a
			pearls[m].flown = -move.duration
			return
		if move.effect == Move.CIRCUIT:
			_fly(m, m, _squad._world_positions[m])
			pearls[m].before = -1
			return
	for s: int in pearls:
		var pearl: Pearl = pearls[s]
		if pearl.holder == m or pearl.lying.is_finite() or not _squad._stands(s):
			continue
		pearl.before = pearl.holder
		_fly(s, m, _squad._world_positions[pearl.holder])
		_squad.deed_done.emit(&"PEARL_PASSED", 1, s)
		_squad.deed_done.emit(&"PEARL_PASSES", 1, s)
		_charge(s, 1)


func _charge(s: int, more: int) -> void:
	var most: float = _squad._gauges.usual(s)
	var was: float = _squad._gauges.value(s)
	_squad._gauges._put(s, minf(was + more, most))
	if was >= most or _squad._gauges.value(s) < most:
		return
	_squad.deed_done.emit(&"PEARL_FILLED", 1, s)
	var rain: PassiveData = _squad._inborn.with(s, Effect.DOWNFALL)
	if rain != null:
		_squad._gauges._put(s, 0.0)
		_squad.rain_wanted.emit(s, rain.element, rain.seconds)
		_squad.sights.rains[s] = rain.seconds


## Pearls Before Swine ne ha presi count: ogni tanti la perla si carica.
func caught(s: int, count: int, each: int) -> void:
	if pearls.has(s) and each > 0:
		_charge(s, floori(float(count) / each))


# --- Il giro ------------------------------------------------------------------

## I punti del giro della perla di m: da lui, e poi gli altri mostri in piedi, in tondo. Con meno di tre c'è anche il
## domatore.
func ring_of(m: int) -> PackedVector2Array:
	var own: Vector2 = _squad._world_positions[m] if m < _squad._world_positions.size() else Vector2.ZERO
	var spots: Array[Vector2] = []
	for k: int in _squad.monsters.size():
		if k != m and _squad._stands(k):
			spots.append(_squad._world_positions[k])
	if spots.size() < 2:
		spots.append(_squad._tamer_pos)
	var middle: Vector2 = own
	for spot: Vector2 in spots:
		middle += spot
	middle /= spots.size() + 1.0
	var start: float = (own - middle).angle()
	spots.sort_custom(func(p: Vector2, q: Vector2) -> bool: return fposmod((p - middle).angle() - start, TAU) < fposmod((q - middle).angle() - start, TAU))
	return PackedVector2Array([own] + spots)


# --- La mira ------------------------------------------------------------------

## Cosa dice la carta della mossa di m, con le perle come saranno quando tocca a lei (seen: di chi → [chi ce l'ha, carica]).
func foresee(m: int, move: TechniqueData, seen: Dictionary) -> String:
	var said: String = ""
	for s: int in pearls:
		if pearls[s].lying.is_finite() and not (s == m and (move.effect == Move.PEARL_TOSS or move.effect == Move.CIRCUIT)) or not _squad._stands(s):
			continue
		var now: Array = seen.get(s, [pearls[s].holder, charge(s)])
		var most: int = roundi(_squad._gauges.usual(s))
		if s == m and move.effect == Move.CIRCUIT:
			move.circuit = ring_of(m)
			move.laps = 1 + int(now[1])
			said = "la perla fa %d gir%s" % [move.laps, "o" if move.laps == 1 else "i"]
			seen[s] = [s, 0]
			continue
		if s == m and move.effect == Move.PEARL_TOSS:
			said = "ne tiene per aria %d; ogni %d la perla si carica" % [move.hangs, move.hangs_each]
			continue
		if now[0] == m:
			if int(now[1]) > 0:
				said = "ha la perla: solleva i primi %d" % (int(now[1]) * gauge_of(s).lift_each)
			continue
		var grown: int = mini(int(now[1]) + 1, most)
		said = "la perla vola qui: carica %d" % grown
		seen[s] = [m, grown]
	return said
