class_name SquadBell
extends RefCounted
## Il ragno palombaro (GaugeData.Fill.BELL): il retino, e la sua campana d'acqua, che tiene l'orda (HordeBell). Con lui
## Aria buona e Casa sua. È un pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect

var _squad: Squad
var _tended: Dictionary[int, bool] = {}
## Le campane, come le dice l'orda: [di chi, dove, quanto è larga, quanti dentro, quanti ne tiene, quanto manca].
var bells: Array[Array] = []
var _aimed: Vector2 = Vector2.INF


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.BELL else null


func reset(m: int = -1) -> void:
	for k: int in _tended.keys():
		if m == -1 or k == m:
			_drop(k)


func _drop(m: int) -> void:
	if _tended.erase(m):
		_squad.bell_dropped.emit(m)


func advance(_sim_delta: float) -> void:
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		var away: bool = _squad._is_out(m) and not _squad._is_down(m) and _tended.has(m) and _squad._inborn.has(m, Effect.HIS_HOUSE)
		if not _squad._stands(m) and not away and not (_tended.has(m) and _squad._arriving[m] == 1):
			_drop(m)
			continue
		var tender: HordeBell.Tender = HordeBell.Tender.new()
		tender.most = roundi(_squad._gauges.usual(m))
		tender.wide = gauge.radius_at(_squad._stage[m]) * _squad._stat_multiplier(m, MonsterData.Stat.AREA)
		tender.seconds = gauge.hold_seconds
		tender.reach = gauge.reach
		tender.slow = gauge.weight_slow
		tender.slow_seconds = gauge.slow_seconds
		tender.affinity = _squad._stat_multiplier(m, MonsterData.Stat.AFFINITY)
		tender.element = _squad.monsters[m].primary_type
		tender.conducts = _squad._inborn.has(m, Effect.CONDUCTOR)
		tender.away = away
		_tended[m] = true
		_squad.bell_tended.emit(m, tender)
	for slot: int in _squad._techniques.size():
		if _squad._techniques[slot].seeks_bell:
			_squad._techniques[slot].eye_at = at_of(_squad._technique_owner[slot])


func told(now: Array[Array]) -> void:
	bells = now
	var shelters: Array[Array] = []
	for m: int in _squad.monsters.size():
		if gauge_of(m) == null:
			continue
		var bell: Array = _bell(m)
		_squad._gauges._put(m, bell[3] if not bell.is_empty() else 0)
		if not bell.is_empty() and _squad._inborn.has(m, Effect.GOOD_AIR):
			shelters.append([m, bell[1], bell[2]])
	_squad.shelters_told.emit(shelters)


func _bell(m: int) -> Array:
	for bell: Array in bells:
		if bell[0] == m:
			return bell
	return []


## Dove si tuffa Take the Plunge (INF = la campana non c'è, o è vuota: si mira).
func at_of(m: int) -> Vector2:
	var bell: Array = _bell(m)
	return bell[1] if not bell.is_empty() and bell[3] > 0 else Vector2.INF


## Quanto è più largo il tuffo: quanto la campana.
func wider(m: int, move: TechniqueData) -> float:
	if not move.seeks_bell or not at_of(m).is_finite():
		return 1.0
	return float(_bell(m)[2]) / maxf(_squad._stat_multiplier(m, MonsterData.Stat.AREA) * move.source_file().radius, 0.01)


## Retino: pesca il più vicino al domatore. Verso chi (INF = nessuno).
func throw(m: int, data: MonsterData, origin: Vector2, reach: float) -> Vector2:
	if _squad._fruits.recipe(m) != null:
		var foe: Vector2 = _squad._fruits.aim(m, data, origin, reach)
		if foe.is_finite():
			# Il colpo è quello dei frutti, più forte a campana piena; il retino pesca e basta.
			_squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, origin, foe, data.base_attack_radius, 1.0 + (gauge_of(m).crowd_damage if gauge_of(m) != null and _squad._gauges.is_full(m) else 0.0))
			_squad.net_wanted.emit(m, origin, reach, _squad._fruits.quiet(m), 0.0)
		return foe
	_aimed = Vector2.INF
	_squad.net_wanted.emit(m, origin, reach, _squad._base_attack(m, data), gauge_of(m).crowd_damage if gauge_of(m) != null else 0.0)
	return _aimed


func thrown(_m: int, at: Vector2) -> void:
	_aimed = at


func note_for(m: int, move: TechniqueData) -> String:
	if gauge_of(m) == null:
		return ""
	var bell: Array = _bell(m)
	if move.seeks_bell:
		return "campana: %d dentro, colpo +%d%%" % [bell[3], roundi(move.gauge_damage_bonus * bell[3] * 100.0)] if at_of(m).is_finite() else "nessuno nella campana: vale il %d%%" % roundi(move.bell_missing * 100.0)
	if move.effect == TechniqueData.Effect.BELL:
		var held: int = bell[3] if not bell.is_empty() else 0
		return "campana: %d dentro, posto per altri %d" % [held, roundi(_squad._gauges.usual(m)) - held]
	return ""
