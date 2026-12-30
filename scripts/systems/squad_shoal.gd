class_name SquadShoal
extends RefCounted
## Il martin pescatore (GaugeData.Fill.SHOAL): dov'è il banco (lo cerca l'orda, HordeShoal) e chi ci mira:
## la Fiocinata, Deep Dive e Hall of Mirrors. Con lui le passive Acqua vera e Specchietto per le
## allodole. È un pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect

var _squad: Squad
## Il banco di ogni martin: dove (INF = non c'è), quanti nemici, quanta parte ha il segno d'Acqua.
var _at: Dictionary[int, Vector2] = {}
var _count: Dictionary[int, int] = {}
var _wet: Dictionary[int, float] = {}
var _sought: Dictionary[int, bool] = {}
## Acqua vera: chi l'ha già usata in questa raffica.
var _again: Dictionary[int, bool] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.SHOAL else null


func reset(m: int = -1) -> void:
	for k: int in _sought.keys():
		if m == -1 or k == m:
			_lose(k)


func _lose(m: int) -> void:
	_sought.erase(m)
	_at.erase(m)
	_count.erase(m)
	_wet.erase(m)
	_squad.shoal_lost.emit(m)
	_squad.shoal_changed.emit(m, Vector2.INF, 0.0, 0)
	if _squad._wile_view != null:
		_squad._wile_view.set_bank(m, Vector2.INF, 0.0, 0)


## Dov'è il banco del mostro m (INF = non ne ha).
func at_of(m: int) -> Vector2:
	return _at.get(m, Vector2.INF)


func count_of(m: int) -> int:
	return _count.get(m, 0)


func radius_of(m: int) -> float:
	return gauge_of(m).radius_at(_squad._stage[m])


## Quanto è più largo il cerchio di una mossa sul banco, allo stadio del mostro m.
func grown(m: int) -> float:
	var gauge: GaugeData = gauge_of(m)
	return gauge.radius_at(_squad._stage[m]) / maxf(gauge.radius_at(0), 0.01) if gauge != null else 1.0


func advance() -> void:
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		if not _squad._stands(m):
			if _sought.has(m):
				_lose(m)
				_squad._gauges.carry(m, 0)
			continue
		_sought[m] = true
		_squad.shoal_sought.emit(m, _squad._tamer_pos, gauge.reach, radius_of(m), gauge)
	for slot: int in _squad._techniques.size():
		var move: TechniqueData = _squad._techniques[slot]
		if move.seeks_shoal:
			move.eye_at = at_of(_squad._technique_owner[slot])


## L'orda dice dov'è il banco di m.
func told(m: int, at: Vector2, count: int, wet: float) -> void:
	if not _sought.has(m) or gauge_of(m) == null:
		return
	_at[m] = at
	_count[m] = count
	_wet[m] = wet
	_squad._gauges.carry(m, count)
	_squad.shoal_changed.emit(m, at, radius_of(m), count)
	_squad._wiles_shown().set_bank(m, at, radius_of(m), count)


## Dove mira la Fiocinata del mostro m da origin: in mezzo al banco, se ci arriva (INF = no).
func target_for(m: int, origin: Vector2, reach: float) -> Vector2:
	var at: Vector2 = at_of(m)
	return at if at.is_finite() and at.distance_to(origin) <= reach + radius_of(m) else Vector2.INF


## Cosa promette la mossa del mostro m ("" = niente): quanto fanno di più i colpi nel banco.
func note_for(m: int, move: TechniqueData) -> String:
	if gauge_of(m) == null or not at_of(m).is_finite() or not move.hurts():
		return ""
	var more: float = minf(gauge_of(m).crowd_damage * count_of(m), gauge_of(m).crowd_damage_most)
	if move.crowd_growth > 0.0:
		more = minf(move.crowd_growth * count_of(m), move.crowd_growth_max)
	return "banco di %d: +%d%%%s" % [count_of(m), roundi(more * 100.0), "" if move.seeks_shoal else " lì dentro"]


# --- Acqua vera, Specchietto per le allodole ----------------------------------

func open_burst() -> void:
	_again.clear()


## Acqua vera: Deep Dive del mostro m torna subito pronto.
func keeps_ready(m: int, move: TechniqueData) -> bool:
	var passive: PassiveData = _squad._inborn.with(m, Effect.REAL_WATER)
	if passive == null or not move.seeks_shoal or not move.hurts() or _again.has(m) or _wet.get(m, 0.0) < passive.bonus:
		return false
	_again[m] = true
	return true


## La mossa del mostro m è partita da a a b: resta la piuma lucida.
func launched(m: int, a: Vector2, b: Vector2) -> void:
	var passive: PassiveData = _squad._inborn.with(m, Effect.LARK_MIRROR)
	if passive != null:
		_squad.bait_left.emit(HordeWiles.Bait.FEATHER, m, LaunchForecast.aimed_point(PackedVector2Array([a, b])), passive.radius, passive.seconds)
