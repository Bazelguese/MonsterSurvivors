class_name SquadGauges
extends RefCounted
## Le riserve dei mostri delle linee entrate dopo le prime otto (GaugeData): il calore dello
## scarabeo, gli anelli del barracuda, i sigilli della sfinge, la pressione dello squalo, gli
## anelli di vetro del lombrico, il sorriso del coniglio, i semi del leone. Quanto ce n'è, come si
## riempie, cosa ne fanno le mosse. È un pezzo della Squadra: i segnali sono i suoi.

## Quanto deve cambiare per dirlo, in parte del massimo.
const TELL_STEP: float = 0.05
## Quanto deve scendere, in parte del massimo, perché riempirsi conti di nuovo.
const REARM_SHARE: float = 0.5
## Quante punte servono perché il fulmine del cervo sia lungo (l'impresa).
const LONG_BOLT: int = 5

## Chi brucia adesso, e quanto (lo dice l'orda, se in campo c'è chi lo vuole sapere).
var fires: PackedVector2Array = PackedVector2Array()
var heats: PackedFloat32Array = PackedFloat32Array()
## Dove sono i denti di leone (lo dice l'orda).
var flowers: PackedVector2Array = PackedVector2Array()
var _squad: Squad
var _values: Dictionary[int, float] = {}
var _told: Dictionary[int, float] = {}
var _filled: Dictionary[int, bool] = {}
## Chi si riempie da fermo: 1 = sta cambiando posto.
var _moving: Dictionary[int, bool] = {}
var _watching: bool = false
## Full Throttle: quanto può andare oltre il massimo, e per quanti secondi di gioco.
var _over: Dictionary[int, Vector2] = {}
## Secondi a riserva piena, per chi li conta.
var _full_time: Dictionary[int, float] = {}


func _init(squad: Squad) -> void:
	_squad = squad


## La squadra è nuova, o nel posto monster c'è un altro (-1 = tutti).
func reset(monster: int = -1) -> void:
	for m: int in _squad.monsters.size():
		if monster != -1 and m != monster:
			continue
		var had: bool = _told.has(m)
		for memory: Dictionary in [_values, _told, _filled, _moving, _over, _full_time]:
			memory.erase(m)
		if of(m) != null:
			if of(m).starts_full:
				_values[m] = usual(m)
				_filled[m] = true
			elif of(m).starts_with > 0:
				_values[m] = float(of(m).starts_with)
			_tell(m)
		elif had:
			_squad.gauge_changed.emit(m, 0.0, 0.0)
			_squad.seeds_told.emit(m, 0, null, 1.0, 1.0)


## La riserva del mostro m (null = non ne ha una).
func of(m: int) -> GaugeData:
	return _squad.monsters[m].gauge if m >= 0 and m < _squad.monsters.size() else null


func value(m: int) -> float:
	return _values.get(m, 0.0)


## Quanta ce ne può stare, senza quello che Full Throttle aggiunge.
func usual(m: int) -> float:
	var gauge: GaugeData = of(m)
	return float(gauge.maximum_at(_squad._stage[m])) if gauge != null else 0.0


## Quanta ce ne può stare adesso.
func maximum(m: int) -> float:
	return usual(m) + (_over[m].x if _over.has(m) else 0.0)


## Quanto è piena (1 = il massimo di sempre).
func share(m: int) -> float:
	var most: float = usual(m)
	return clampf(value(m) / most, 0.0, 1.0) if most > 0.0 else 0.0


func is_full(m: int) -> bool:
	return usual(m) > 0.0 and value(m) >= usual(m) - 0.001


## Quanto contano i premi della mossa con held di riserva: la parte del massimo, o quante unità
## intere sono.
func filled(m: int, move: TechniqueData, held: float) -> float:
	if move.gauge_per_unit:
		return floorf(held + 0.001)
	return held / usual(m) if usual(m) > 0.0 else 0.0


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


## Ne ha proprio tante, anche oltre quelle che tiene di solito (le prede: un élite ne vale tre).
func carry(m: int, count: int) -> void:
	if of(m) == null:
		return
	if count > usual(m):
		_over[m] = Vector2(count - usual(m), INF)
	else:
		_over.erase(m)
	_put(m, count)


func is_over(m: int) -> bool:
	return _over.has(m)


func _put(m: int, amount: float) -> void:
	var most: float = usual(m)
	var before: float = value(m)
	var now: float = clampf(amount, 0.0, maximum(m))
	_values[m] = now
	if now >= before + 1.0 or floorf(now) > floorf(before):
		_squad.deed_done.emit(&"GAUGE_GAINED", int(floorf(now) - floorf(before)), m)
	if now <= most * REARM_SHARE:
		_filled.erase(m)
	elif now >= most and not _filled.has(m):
		_filled[m] = true
		_squad.gauge_filled.emit(m)
	var told: float = _told.get(m, -1.0)
	if absf(now - told) >= most * TELL_STEP or now != told and (now <= 0.0 or now >= most or floorf(now) != floorf(told)):
		_tell(m)


func _tell(m: int) -> void:
	_told[m] = value(m)
	_squad.gauge_changed.emit(m, value(m), maximum(m))
	# Il posto può essere passato a un mostro senza riserva.
	var gauge: GaugeData = of(m)
	if gauge != null and gauge.seeds != null:
		_squad.seeds_told.emit(m, floori(value(m) + 0.001), gauge.seeds, _squad._stat_multiplier(m, MonsterData.Stat.POWER), _squad._stat_multiplier(m, MonsterData.Stat.AFFINITY))


# --- Come si riempiono --------------------------------------------------------

func advance(sim_delta: float) -> void:
	_watch()
	if sim_delta <= 0.0:
		return
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = of(m)
		if gauge == null or _squad._is_out(m) or _squad._is_down(m) or _squad._arriving[m] == 1:
			continue
		_wear_over(m, sim_delta)
		if is_full(m):
			_full_time[m] = _full_time.get(m, 0.0) + sim_delta
			if _full_time[m] >= 1.0:
				_full_time[m] -= 1.0
				_squad.deed_done.emit(&"GAUGE_FULL_SECONDS", 1, m)
		match gauge.fill:
			GaugeData.Fill.NEAR_BURNING:
				if near_fire(m, gauge.radius):
					gain(m, sim_delta / gauge.seconds_each)
				elif value(m) > 0.0:
					gain(m, -gauge.fade_per_second * sim_delta)
			GaugeData.Fill.STANDING:
				if not _moving.has(m) and m != _squad._ridden:
					gain(m, sim_delta / gauge.seconds_each)
			GaugeData.Fill.CLOCK:
				rise(m, sim_delta / gauge.seconds_each)
			GaugeData.Fill.NEAR_TAMER:
				rise(m, sim_delta / (gauge.seconds_pressed if _is_pressed(gauge) else gauge.seconds_each))


## Sale fino al massimo di sempre, mai oltre.
func rise(m: int, amount: float) -> void:
	if value(m) < usual(m):
		gain(m, minf(amount, usual(m) - value(m)))


func _is_pressed(gauge: GaugeData) -> bool:
	return _squad.horde != null and _squad.horde.nearest_enemy_position(_squad._tamer_pos, gauge.radius).is_finite()


## Il domatore ha fatto tanta strada (mounted = in sella).
func walked(distance: float, mounted: bool) -> void:
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = of(m)
		if gauge != null and gauge.fill == GaugeData.Fill.STEPS and not _squad._is_out(m) and not _squad._is_down(m) and _squad._arriving[m] == 0:
			rise(m, distance / (gauge.steps_each * (2.0 if mounted else 1.0)))


## Sente tremare: il mostro m ne accende una.
func felt(m: int) -> void:
	rise(m, 1.0)


# I secondi oltre il massimo passano: finiti, quello che c'è in più si perde.
func _wear_over(m: int, sim_delta: float) -> void:
	if not _over.has(m):
		return
	_over[m].y -= sim_delta
	if _over[m].y <= 0.0:
		_end_over(m)


func _end_over(m: int) -> void:
	_over.erase(m)
	_put(m, value(m))
	_tell(m)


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

## Quanta ne spende la mossa del mostro m se ne ha held; over = è oltre il massimo.
func price(m: int, move: TechniqueData, held: float, over: bool) -> float:
	if move.gauge_spend != 0:
		return held if move.gauge_spend < 0 else minf(float(move.gauge_spend), held)
	if not _spends(of(m), move):
		return 0.0
	return held if over else held * of(m).spending_share


# Una mossa qualunque dell'elemento che la spende (squalo: il Metallo). Solo se ferisce.
static func _spends(gauge: GaugeData, move: TechniqueData) -> bool:
	return gauge != null and gauge.spending_element != null and move.type == gauge.spending_element and move.hurts()


## Quante volte vale il danno della mossa con held di riserva: il suo premio, quello delle
## mosse che la spendono, e quello delle mosse che crescono o calano con lei.
func worth(m: int, move: TechniqueData, held: float, over: bool) -> float:
	var gauge: GaugeData = of(m)
	if move.gauge_gain >= usual(m) and move.gauge_over <= 0.0:
		# Last Laugh la riempie tutta, e vale già da piena.
		held = usual(m)
	var times: float = 1.0 + move.gauge_damage_bonus * filled(m, move, held)
	if move.tired_most > 0.0:
		# Burnout: meno fiato ha, più è forte.
		times *= lerpf(move.tired_least, move.tired_most, _lacks(m, held))
	if move.gauge_spend == 0 and _spends(gauge, move):
		times *= 1.0 + gauge.spending_damage * price(m, move, held, over)
	if move.wire_bonus > 0.0:
		# Bigger Fish to Fry: il morso è più forte per ogni filo arrivato.
		times *= 1.0 + move.wire_bonus * floorf(held + 0.001)
	if move.seeks_bell and held < 1.0:
		times *= move.bell_missing
	if move.throws_castle and held < 1.0:
		times *= move.sand_missing
	if move.life_paid > 0.0:
		times *= _squad._pieces.worth(m, move)
	var whole: float = floorf(held + 0.001)
	if move.gauge_spend == 0 and gauge.fill == GaugeData.Fill.SCRAPS:
		times *= 1.0 + gauge.weight_damage * whole
	if gauge.rising_element != null and move.type == gauge.rising_element:
		times *= 1.0 + gauge.rising_damage * whole
	if gauge.falling_element != null and move.type == gauge.falling_element:
		times *= maxf(1.0 - gauge.falling_damage * whole, 0.1)
	return times


# Che parte gli manca (1 = è vuota).
func _lacks(m: int, held: float) -> float:
	return 1.0 - clampf(held / maxf(usual(m), 0.01), 0.0, 1.0)


# Quanto è più larga l'area della mossa con held di riserva.
func _wider(m: int, move: TechniqueData, held: float) -> float:
	return 1.0 + move.gauge_area_bonus * minf(filled(m, move, held), INF if move.gauge_per_unit else 1.0) + move.tired_area * _lacks(m, held)


# Quanto ne dà la mossa a chi la usa.
func _fed_by(m: int, move: TechniqueData) -> float:
	if move.gauge_gain != 0.0:
		return move.gauge_gain
	var gauge: GaugeData = of(m)
	return gauge.feeding_gain if gauge.feeding_element != null and move.type == gauge.feeding_element else 0.0


## Se il mostro m può lanciarla avendone held; se no perché ("" = può).
func refusal(m: int, move: TechniqueData, held: float) -> String:
	if move.effect == TechniqueData.Effect.SCATTER and move.picks == TechniqueData.Picks.AROUND_FLOWERS and flowers.is_empty():
		return "Nessun dente di leone sul campo"
	if move.seeks_prey and not (move.eye_at.is_finite() and move.eye_at.distance_to(_squad._world_positions[m]) <= move.attack_range):
		return "La preda è troppo lontana" if move.eye_at.is_finite() else "Nessuna preda"
	if move.seeks_shoal and not move.eye_at.is_finite():
		return "Nessun banco"
	if move.gauge_needs <= 0:
		return ""
	var gauge: GaugeData = of(m)
	if gauge == null or floorf(held + 0.001) >= move.gauge_needs:
		return ""
	return "Serve %s" % ("almeno un %s" % gauge.unit if move.gauge_needs == 1 else "%s %d" % [gauge.display_name, move.gauge_needs])


## La mossa parte: quanto dura in più. Va chiesto prima di spent.
func seconds_factor(m: int, move: TechniqueData) -> float:
	return 1.0 + move.gauge_seconds_bonus * minf(filled(m, move, value(m)), 1.0 if not move.gauge_per_unit else INF) if of(m) != null else 1.0


## Quanto è più largo il cerchio attorno al domatore: lo dice la mossa stessa, perché mira,
## camera e disegno leggono il suo raggio. Va chiesto prima di spent.
func radius_factor(m: int, move: TechniqueData) -> float:
	if of(m) == null or move.effect != TechniqueData.Effect.WARD and not move.pulls_to_self:
		return 1.0
	return 1.0 + move.gauge_area_bonus * minf(filled(m, move, value(m)), INF if move.gauge_per_unit else 1.0)


## Quanti colpi dà una mossa SCATTER del mostro m che ha held: quelli scritti, o uno per ogni
## unità intera che spende.
func picks_of(m: int, move: TechniqueData, held: float) -> int:
	if move.effect != TechniqueData.Effect.SCATTER:
		return 0
	if of(m) == null:
		# Chi non ha la riserva che spende: quelli scritti nella mossa.
		return move.pick_count
	if move.pick_full > 0:
		# Hair Trigger: da pick_count a riserva vuota fino a pick_full.
		return roundi(lerpf(move.pick_count, move.pick_full, clampf(held / maxf(usual(m), 1.0), 0.0, 1.0)))
	return move.pick_count if move.pick_count > 0 or move.picks == TechniqueData.Picks.AROUND_FLOWERS else floori(held + 0.001)


## La mossa slot parte: dice al combattimento quanto vale la riserva, la spende e, se la
## mossa ne dà, la riempie.
func spent(m: int, slot: int, move: TechniqueData) -> void:
	if of(m) == null:
		return
	var before: float = value(m)
	var over: bool = _over.has(m)
	var damage: float = worth(m, move, before, over)
	if move.effect != TechniqueData.Effect.WARD and not move.pulls_to_self and (damage != 1.0 or move.grows_with_gauge()):
		# Quella oltre il massimo fa più danno, non un'area più larga.
		_squad.technique_ardor_used.emit(slot, damage, _wider(m, move, before))
	var paid: float = price(m, move, before, over)
	_squad._inborn.lends_full(m, slot, move, is_full(m))
	if paid >= 1.0:
		_squad.deed_done.emit(&"GAUGE_SPENT", roundi(paid), m)
	if move.gauge_jumps and paid >= LONG_BOLT:
		_squad.deed_done.emit(&"LONG_BOLT", 1, m)
	if paid > 0.0 or move.gauge_spend != 0:
		if move.gauge_spend < 0 and is_full(m):
			_squad.deed_done.emit(&"GAUGE_SPENT_FULL", 1, m)
		_put(m, before - paid)
		if over:
			_end_over(m)
		_squad._inborn.emptied(m, before, value(m))
	if move.gauge_over_seconds > 0.0:
		_over[m] = Vector2(move.gauge_over, move.gauge_over_seconds)
	gain(m, _fed_by(m, move))
	if of(m).fill == GaugeData.Fill.STANDING and value(m) < 1.0 and move.gauge_spend != 0:
		# Finiti: cambia posto.
		moving(m, true)


## Quante gliene mancano.
func missing(m: int, held: float = value(m)) -> int:
	return maxi(floori(usual(m)) - floori(held + 0.001), 0) if of(m) != null else 0


## Stesso tubo: la mossa di owner, un compagno, riempie anche chi ha la passiva.
func shared(owner: int, move: TechniqueData) -> void:
	for m: int in _sharers(owner, move):
		gain(m, _squad._inborn.with(m, PassiveData.Effect.SAME_PIPE).count)


func forecast_shared(owner: int, move: TechniqueData, held: Dictionary) -> void:
	for m: int in _sharers(owner, move):
		held[m] = minf(held.get(m, value(m)) + _squad._inborn.with(m, PassiveData.Effect.SAME_PIPE).count, maximum(m))


func _sharers(owner: int, move: TechniqueData) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for m: int in _squad.monsters.size():
		if m != owner and _squad._inborn.with(m, PassiveData.Effect.SAME_PIPE) != null and of(m) != null and of(m).feeding_element != null and move.type == of(m).feeding_element:
			out.append(m)
	return out


## Come partirebbe la mossa: [danno, area, durata], quanto valgono. held tiene quanto ne
## resta a ogni mostro dopo le mosse prima (e, sotto [m], chi è oltre il massimo); why_not va
## nella previsione.
func forecast(m: int, move: TechniqueData, held: Dictionary, into: LaunchForecast) -> Vector3:
	if of(m) == null:
		return Vector3.ONE
	var now: float = held.get(m, value(m))
	var over: bool = held.get([m], _over.has(m))
	into.why_not = refusal(m, move, now)
	into.held = now
	var full: float = minf(filled(m, move, now), INF if move.gauge_per_unit else 1.0)
	var times: float = worth(m, move, now, over)
	var paid: float = price(m, move, now, over)
	into.picks = picks_of(m, move, now)
	into.jumps = floori(now + 0.001) if move.gauge_jumps else 0
	into.bounces = SquadFear.bounces(move, now) if move.effect == TechniqueData.Effect.BALLOON else 0
	if move.swell_seconds > 0.0:
		move.knockback_distance *= _squad._fear.push_share(m, move, now)
	into.is_full = now >= usual(m) - 0.001
	into.swings = times != 1.0
	into.returns = move.prey_focus * roundf(now)
	into.bounces = SquadSprint.bites(move, now, usual(m)) if move.effect == TechniqueData.Effect.CHASE else into.bounces
	into.bounces = SquadPlates.bounces(now) if move.effect == TechniqueData.Effect.ROLL else into.bounces
	if paid > 0.0:
		held[[m]] = false
	if move.gauge_over_seconds > 0.0:
		held[[m]] = true
	var wider: float = _wider(m, move, now)
	if move.refills_to > 0.0:
		held[m] = maxf(now, usual(m) * move.refills_to)
		return Vector3(times, wider, 1.0)
	if move.swell_seconds > 0.0:
		held[m] = usual(m)
		return Vector3(times, 1.0, 1.0)
	held[m] = clampf(now - paid + _fed_by(m, move), 0.0, usual(m) + (move.gauge_over if move.gauge_over_seconds > 0.0 else 0.0 if not held.get([m], false) else maximum(m) - usual(m)))
	return Vector3(times, wider, 1.0 + move.gauge_seconds_bonus * full)


## Se in squadra c'è chi ha dei segni da vedere addosso (SignView).
func wants_signs() -> bool:
	for m: int in _squad.monsters.size():
		if _squad._eyes.has_two(m) or of(m) != null and (of(m).shown_as != GaugeData.Shown.NONE or of(m).fill in [GaugeData.Fill.ASH, GaugeData.Fill.SCENT]):
			return true
	return false


## Le luci addosso a chi si carica: [dove, quanto è grande il disegno, quante, il pelo?].
func lights() -> Array[Array]:
	var out: Array[Array] = []
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = of(m)
		if gauge == null or gauge.shown_as == GaugeData.Shown.NONE or _squad._is_out(m) or _squad._is_down(m) or not _squad._scene_spots.is_empty() or not _squad._views[m].visible:
			continue
		out.append([_squad._world_positions[m], _squad.monsters[m].stages[_squad._stage[m]].sprite_size, floori(value(m) + 0.001), share(m), gauge.shown_as, _squad._leap_lift[m], _squad._prints.colors(m)])
	return out


## Dove andrebbe adesso Heatseeker, lanciata da from (INF = non brucia nessuno).
func hottest(from: Vector2, move: TechniqueData) -> Vector2:
	return HordeHeat.hottest(fires, heats, from, _squad._tamer_pos, move.seeks_burning)


## La mossa in cima alla coda non può partire: manca la riserva, o non brucia nessuno.
func fizzles(m: int, move: TechniqueData) -> bool:
	if move.seeks_burning > 0.0 and not hottest(_squad._world_positions[m], move).is_finite():
		return true
	return refusal(m, move, value(m)) != ""
