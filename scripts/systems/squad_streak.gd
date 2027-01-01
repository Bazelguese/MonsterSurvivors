class_name SquadStreak
extends RefCounted
## Il grillo lottatore (GaugeData.Fill.STREAK): sfida il più grosso, uno alla volta, e conta le vittorie di fila.
## Chi è il rivale lo dice l'orda (HordeRivals). Con lui Cambio! e Un volo e via. È un pezzo della Squadra: i
## segnali sono i suoi.

const Effect := PassiveData.Effect
## Quanto accanto al rivale compare chi entra con Cambio!.
const BESIDE: float = 1.3

var _squad: Squad
## Il rivale di ognuno: dov'è, quanto è alto, che numero ha.
var _rival: Dictionary[int, Vector2] = {}
var _tall: Dictionary[int, float] = {}
var _uid: Dictionary[int, int] = {}
## La serie persa di chi ha Un volo e via.
var _lost: Dictionary[int, float] = {}
## Chi ha un rivale in gioco nell'orda.
var _seeking: Dictionary[int, bool] = {}
## Cambio!: [chi esce, dov'era il suo rivale].
var _tag: Array = []
## Chi è entrato così e non ha ancora fatto la sua mossa.
var _openers: Dictionary[int, bool] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.STREAK else null


## Il mostro m non è più lui (-1 = tutti).
func reset(m: int = -1) -> void:
	for k: int in _seeking.keys():
		if m == -1 or k == m:
			_leave(k)
	for memory: Dictionary in [_lost, _openers]:
		for k: int in memory.keys():
			if m == -1 or k == m:
				memory.erase(k)


func _leave(m: int) -> void:
	_seeking.erase(m)
	for memory: Dictionary in [_rival, _tall, _uid]:
		memory.erase(m)
	_squad.rival_left.emit(m)


## Dov'è il rivale di m (INF = non ne ha).
func rival_of(m: int) -> Vector2:
	return _rival.get(m, Vector2.INF)


## Quanto sono alte le fiamme sulle ginocchia.
func glow_of(m: int) -> float:
	return _squad._gauges.share(m) if gauge_of(m) != null else 0.0


## Quanto attacca più in fretta.
func haste(m: int) -> float:
	var gauge: GaugeData = gauge_of(m)
	return 1.0 + gauge.haste_each * floorf(_squad._gauges.value(m) + 0.001) if gauge != null else 1.0


func advance(sim_delta: float) -> void:
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		if not _squad._stands(m):
			if _seeking.has(m):
				_leave(m)
		elif sim_delta > 0.0:
			_seeking[m] = true
			_squad.rival_sought.emit(m, _squad._world_positions[m], gauge, sim_delta)


# --- L'incontro -----------------------------------------------------------------

func told(m: int, at: Vector2, tall: float, uid: int) -> void:
	if not _seeking.has(m):
		return
	_rival[m] = at
	_tall[m] = tall
	_uid[m] = uid


func fell(m: int, elite: bool) -> void:
	var gauge: GaugeData = gauge_of(m)
	if gauge != null:
		_rival[m] = Vector2.INF
		_squad._gauges.gain(m, gauge.elite_worth if elite else 1)


func lost(m: int) -> void:
	var gauge: GaugeData = gauge_of(m)
	if gauge != null:
		_rival[m] = Vector2.INF
		_drop(m, gauge.lost_each)


## È andato a terra: la serie si azzera.
func knocked_out(m: int) -> void:
	if gauge_of(m) != null:
		_drop(m, _squad._gauges.value(m))


func _drop(m: int, amount: float) -> void:
	var before: float = _squad._gauges.value(m)
	if before > 0.0 and _squad._inborn.has(m, Effect.SHAKEN_OFF):
		_lost[m] = maxf(before, _lost.get(m, 0.0))
	_squad._gauges.gain(m, -minf(amount, before))


# Un volo e via: la serie persa torna intera.
func _recover(m: int) -> void:
	if not _lost.has(m):
		return
	_squad._gauges._put(m, maxf(_lost[m], _squad._gauges.value(m)))
	_lost.erase(m)


## La mossa move del mostro owner parte: se è un compagno che porta via il domatore, vola anche lui. E chi è
## entrato con Cambio! ha fatto la sua mossa.
func launched(owner: int, move: TechniqueData) -> void:
	_openers.erase(owner)
	if not move.carries_tamer:
		return
	for m: int in _lost.keys():
		var passive: PassiveData = _squad._inborn.with(m, Effect.SHAKEN_OFF)
		if passive != null and m != owner and _squad._stands(m) and minf(_squad._world_positions[m].distance_to(_squad._tamer_pos), _squad._world_positions[m].distance_to(_squad._world_positions[owner])) <= passive.radius:
			_recover(m)


# --- L'attacco ------------------------------------------------------------------

## Zuccata: chi colpisce il mostro m (INF = non è il momento).
func target(m: int, data: MonsterData, from: Vector2, reach: float) -> Vector2:
	var rival: Vector2 = rival_of(m)
	if rival.is_finite():
		return rival if rival.distance_to(from) <= reach else Vector2.INF
	return _squad._fruits.aim(m, data, from, reach)


# --- Il cambio ------------------------------------------------------------------

func leaves(m: int) -> void:
	var rival: Vector2 = rival_of(m)
	if rival.is_finite() and _squad._inborn.has(m, Effect.TAG_TEAM) and not _squad._is_down(m):
		_tag = [m, rival]


## Il mostro m entra: dove compare, se il grillo gli ha toccato la mano (INF = dove entrerebbe).
func hands(m: int) -> Vector2:
	if _tag.is_empty():
		return Vector2.INF
	var rival: Vector2 = _tag[1]
	_squad.rival_tagged.emit(_tag[0], m)
	_openers[m] = true
	_tag = []
	var side: Vector2 = _squad._tamer_pos - rival
	return rival + (side.normalized() if side.length_squared() > 0.01 else Vector2.RIGHT) * BESIDE


func forget_tag() -> void:
	_tag = []


## Il mostro m è rientrato dalla riserva.
func entered(m: int) -> void:
	if _squad._inborn.has(m, Effect.SHAKEN_OFF):
		_recover(m)


## La frase sulla carta della mira.
func note_for(m: int, move: TechniqueData) -> String:
	if _openers.has(m) and move.hurts():
		return "cambio! sul rivale vale come su una debolezza"
	if move.flees_below > 0.0 and gauge_of(m) != null:
		var wins: int = floori(_squad._gauges.value(m) + 0.001)
		return "%d vittori%s di fila" % [wins, "a" if wins == 1 else "e"]
	return ""
