class_name SquadGauges
extends RefCounted
## Le riserve dei mostri delle linee entrate dopo le prime otto (GaugeData): il calore dello
## scarabeo, gli anelli del barracuda, i sigilli della sfinge. Quanto ce n'è, come si
## riempie, cosa ne fanno le mosse. È un pezzo della Squadra: i segnali sono i suoi.

## Quanto deve cambiare per dirlo, in parte del massimo.
const TELL_STEP: float = 0.05
## Quanto deve scendere, in parte del massimo, perché riempirsi conti di nuovo.
const REARM_SHARE: float = 0.5

## Chi brucia adesso, e quanto (lo dice l'orda, se in campo c'è chi lo vuole sapere).
var fires: PackedVector2Array = PackedVector2Array()
var heats: PackedFloat32Array = PackedFloat32Array()
var _squad: Squad
var _values: Dictionary[int, float] = {}
var _told: Dictionary[int, float] = {}
var _filled: Dictionary[int, bool] = {}
## Chi si riempie da fermo: 1 = sta cambiando posto.
var _moving: Dictionary[int, bool] = {}
var _watching: bool = false


func _init(squad: Squad) -> void:
	_squad = squad


## La squadra è nuova, o nel posto monster c'è un altro (-1 = tutti).
func reset(monster: int = -1) -> void:
	for m: int in _squad.monsters.size():
		if monster != -1 and m != monster:
			continue
		var had: bool = _told.has(m)
		for memory: Dictionary in [_values, _told, _filled, _moving]:
			memory.erase(m)
		if of(m) != null:
			_tell(m)
		elif had:
			_squad.gauge_changed.emit(m, 0.0, 0.0)


## La riserva del mostro m (null = non ne ha una).
func of(m: int) -> GaugeData:
	return _squad.monsters[m].gauge if m >= 0 and m < _squad.monsters.size() else null


func value(m: int) -> float:
	return _values.get(m, 0.0)


func maximum(m: int) -> float:
	var gauge: GaugeData = of(m)
	return float(gauge.maximum_at(_squad._stage[m])) if gauge != null else 0.0


func share(m: int) -> float:
	var most: float = maximum(m)
	return clampf(value(m) / most, 0.0, 1.0) if most > 0.0 else 0.0


## Quanto è più larga adesso l'area dell'attacco base.
func base_area(m: int) -> float:
	var gauge: GaugeData = of(m)
	return 1.0 + gauge.base_area_bonus * share(m) if gauge != null else 1.0


func gain(m: int, amount: float) -> void:
	if of(m) != null and amount != 0.0:
		_put(m, value(m) + amount)


## Lo stadio è cambiato: il massimo può essere un altro.
func grown(m: int) -> void:
	if of(m) != null:
		_told.erase(m)
		_put(m, value(m))
		_tell(m)


func _put(m: int, amount: float) -> void:
	var most: float = maximum(m)
	var now: float = clampf(amount, 0.0, most)
	_values[m] = now
	if now <= most * REARM_SHARE:
		_filled.erase(m)
	elif now >= most and not _filled.has(m):
		_filled[m] = true
		_squad.gauge_filled.emit(m)
	var told: float = _told.get(m, -1.0)
	if absf(now - told) >= most * TELL_STEP or now != told and (now <= 0.0 or now >= most):
		_tell(m)


func _tell(m: int) -> void:
	_told[m] = value(m)
	_squad.gauge_changed.emit(m, value(m), maximum(m))


# --- Come si riempiono --------------------------------------------------------

func advance(sim_delta: float) -> void:
	_watch()
	if sim_delta <= 0.0:
		return
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = of(m)
		if gauge == null or _squad._is_out(m) or _squad._is_down(m) or _squad._arriving[m] == 1:
			continue
		match gauge.fill:
			GaugeData.Fill.NEAR_BURNING:
				if near_fire(m, gauge.radius):
					gain(m, sim_delta / gauge.seconds_each)
				elif value(m) > 0.0:
					gain(m, -gauge.fade_per_second * sim_delta)
			GaugeData.Fill.STANDING:
				if not _moving.has(m) and m != _squad._ridden:
					gain(m, sim_delta / gauge.seconds_each)


# L'orda dice chi brucia solo se in campo c'è chi si scalda, o chi ha una mossa che cerca il fuoco.
func _watch() -> void:
	var wanted: bool = false
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = of(m)
		wanted = wanted or gauge != null and gauge.fill == GaugeData.Fill.NEAR_BURNING and not _squad._is_out(m)
	for slot: int in _squad._techniques.size():
		wanted = wanted or _squad._techniques[slot].seeks_burning > 0.0 and not _squad._is_out(_squad._technique_owner[slot])
	if wanted != _watching:
		_watching = wanted
		_squad.burning_wanted.emit(wanted)


func told_fires(spots: PackedVector2Array, how_hot: PackedFloat32Array) -> void:
	fires = spots
	heats = how_hot


## Se qualcuno brucia entro reach dal mostro m.
func near_fire(m: int, reach: float) -> bool:
	var at: Vector2 = _squad._world_positions[m]
	for spot: Vector2 in fires:
		if spot.distance_squared_to(at) <= reach * reach:
			return true
	return false


## Il mostro m cambia posto (o è arrivato): intanto non si carica.
func moving(m: int, on: bool) -> void:
	if on:
		_moving[m] = true
		_squad._check_timer[m] = 0.0  # guarda subito dove sono i nemici
	else:
		_moving.erase(m)


func is_moving(m: int) -> bool:
	return _moving.has(m)


## Heatseeker del mostro source ha spento count nemici.
func drank(source: int, count: int, technique: TechniqueData) -> void:
	if technique != null:
		gain(source, technique.drinks_burn * count)


## Dei nemici caduti mentre bruciavano, quanti erano vicini a chi si scalda: conta per
## la sua evoluzione.
func burned(positions: PackedVector2Array, died: PackedByteArray) -> void:
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = of(m)
		if gauge == null or gauge.fill != GaugeData.Fill.NEAR_BURNING or _squad._is_out(m) or _squad._is_down(m):
			continue
		var near: int = 0
		for k: int in positions.size():
			near += int(died[k] == 1 and positions[k].distance_to(_squad._world_positions[m]) <= gauge.radius)
		if near > 0:
			_squad.burned_nearby.emit(near, m)


# --- Le mosse che la spendono -------------------------------------------------

## Quanta ne spende la mossa se il mostro ne ha held.
static func price(move: TechniqueData, held: float) -> float:
	return held if move.gauge_spend < 0 else minf(float(move.gauge_spend), held)


## Se il mostro m può lanciarla avendone held; se no perché ("" = può).
func refusal(m: int, move: TechniqueData, held: float) -> String:
	if move.gauge_needs <= 0:
		return ""
	var gauge: GaugeData = of(m)
	if gauge == null or floorf(held + 0.001) >= move.gauge_needs:
		return ""
	return "Serve %s" % ("almeno un %s" % gauge.unit if move.gauge_needs == 1 else "%s %d" % [gauge.display_name, move.gauge_needs])


## La mossa parte: quanto dura in più. Va chiesto prima di spent.
func seconds_factor(m: int, move: TechniqueData) -> float:
	return 1.0 + move.gauge_seconds_bonus * share(m) if of(m) != null else 1.0


## Quanto è più largo il cerchio attorno al domatore: lo dice la mossa stessa, perché mira,
## camera e disegno leggono il suo raggio. Va chiesto prima di spent.
func radius_factor(m: int, move: TechniqueData) -> float:
	return 1.0 + move.gauge_area_bonus * share(m) if of(m) != null and move.effect == TechniqueData.Effect.WARD else 1.0


## La mossa slot parte: dice al combattimento quanto vale la riserva, e la spende.
func spent(m: int, slot: int, move: TechniqueData) -> void:
	if of(m) == null or move.gauge_spend == 0:
		return
	var full: float = share(m)
	if move.effect != TechniqueData.Effect.WARD and (move.gauge_damage_bonus > 0.0 or move.gauge_area_bonus > 0.0):
		_squad.technique_ardor_used.emit(slot, 1.0 + move.gauge_damage_bonus * full, 1.0 + move.gauge_area_bonus * full)
	var before: float = value(m)
	_put(m, before - price(move, before))
	_squad._inborn.emptied(m, before, value(m))
	if of(m).fill == GaugeData.Fill.STANDING and value(m) < 1.0:
		# Finiti: cambia posto.
		moving(m, true)


## Come partirebbe la mossa: [danno, area, durata], quanto valgono. held tiene quanto ne
## resta a ogni mostro dopo le mosse prima; why_not va nella previsione.
func forecast(m: int, move: TechniqueData, held: Dictionary, into: LaunchForecast) -> Vector3:
	if of(m) == null:
		return Vector3.ONE
	var now: float = held.get(m, value(m))
	into.why_not = refusal(m, move, now)
	var full: float = clampf(now / maximum(m), 0.0, 1.0) if maximum(m) > 0.0 else 0.0
	held[m] = now - price(move, now)
	return Vector3(1.0 + move.gauge_damage_bonus * full, 1.0 + move.gauge_area_bonus * full, 1.0 + move.gauge_seconds_bonus * full)


## Dove andrebbe adesso Heatseeker, lanciata da from (INF = non brucia nessuno).
func hottest(from: Vector2, move: TechniqueData) -> Vector2:
	return HordeHeat.hottest(fires, heats, from, _squad._tamer_pos, move.seeks_burning)


## La mossa in cima alla coda non può partire: manca la riserva, o non brucia nessuno.
func fizzles(m: int, move: TechniqueData) -> bool:
	if move.seeks_burning > 0.0 and not hottest(_squad._world_positions[m], move).is_finite():
		return true
	return refusal(m, move, value(m)) != ""
