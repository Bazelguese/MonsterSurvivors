class_name SquadCocoons
extends RefCounted
## Il bruco di ferro (GaugeData.Fill.COCOONS): quanti nemici ha chiusi nei bozzoli (li tiene l'orda,
## HordeCocoons), su chi sputa il filo, e la passiva Esce diverso. È un pezzo della Squadra: i segnali
## sono i suoi.

const Effect := PassiveData.Effect
## Per il filo guarda al più tanti nemici, saltando chi è già chiuso; e quanto vicino a un bozzolo è lui.
const TRIES: int = 8
const SAME: float = 0.12
const STEP: float = 0.02

var _squad: Squad
var spots: PackedVector2Array = PackedVector2Array()
## Chi è appena entrato dalla riserva col bruco in campo: la sua prossima mossa è diversa.
var _fresh: Dictionary[int, PassiveData] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.COCOONS else null


func reset(m: int = -1) -> void:
	if m == -1:
		_fresh.clear()
		spots = PackedVector2Array()
	else:
		_fresh.erase(m)


func shown(marks: Array[Array]) -> void:
	spots = PackedVector2Array()
	for mark: Array in marks:
		if mark[2] == -1:
			spots.append(mark[0])


func told(m: int, count: int) -> void:
	if gauge_of(m) != null:
		_squad._gauges.carry(m, count)


## Dove sputa il filo: il più vicino che non è già chiuso (INF = nessuno).
func target(m: int, data: MonsterData, origin: Vector2, reach: float) -> Vector2:
	var near: Vector2 = _squad._fruits.aim(m, data, origin, reach)
	var tries: int = 0
	while near.is_finite() and _is_wrapped(near) and tries < TRIES:
		tries += 1
		near = _squad.horde.nearest_enemy_position(origin, reach, near.distance_to(origin) + STEP)
	return near if near.is_finite() and not _is_wrapped(near) else Vector2.INF


func _is_wrapped(at: Vector2) -> bool:
	for spot: Vector2 in spots:
		if spot.distance_to(at) < SAME:
			return true
	return false


## Il colpo del filo: porta con sé quanti ne servono per un bozzolo a questo stadio.
func thread(m: int, attack: AttackInfo) -> void:
	var gauge: GaugeData = gauge_of(m)
	attack.single_target = true
	attack.silk = gauge
	attack.silk_needs = gauge.threads[clampi(_squad._stage[m], 0, gauge.threads.size() - 1)] if gauge != null and not gauge.threads.is_empty() else 0


# --- Esce diverso -------------------------------------------------------------

## Il mostro i è entrato dalla riserva: se in campo c'è chi ha la passiva, esce da un bozzolo.
func entered(i: int) -> void:
	for m: int in _squad.monsters.size():
		var passive: PassiveData = _squad._inborn.with(m, Effect.CAME_OUT_DIFFERENT)
		if passive != null and m != i:
			_fresh[i] = passive


## La mossa move del mostro m sta partendo: la prima dopo l'entrata non sente le resistenze, e rompe l'armatura.
func lend(m: int, move: TechniqueData, before: Dictionary) -> void:
	move.cracks = Vector2.ZERO
	move.silk = gauge_of(m) if move.wraps else null
	if not _fresh.has(m) or not move.hurts():
		return
	if not before.has("ignores_resistance"):
		before["ignores_resistance"] = move.ignores_resistance
	move.ignores_resistance = true
	move.cracks = Vector2(_fresh[m].bonus, _fresh[m].seconds)
	_fresh.erase(m)


## Lo stesso per la previsione (vale per la prima in coda: changed dice chi l'ha già usata). Cosa promette ("" = niente).
func foresee(m: int, move: TechniqueData, forecast: LaunchForecast, changed: Dictionary[int, bool]) -> String:
	if not _fresh.has(m) or not move.hurts() or changed.has(m):
		return ""
	changed[m] = true
	forecast.full_damage = true
	return "esce diverso: niente resistenze, e rompe l'armatura"
