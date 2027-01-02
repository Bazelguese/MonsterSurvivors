class_name SquadDecoy
extends RefCounted
## Il diavolo spinoso (GaugeData.Fill.DECOY): la testa finta, che prende i morsi destinati al domatore. Chi la
## morde lo dice l'orda (HordeHeads), i colpi degli élite EliteAttacks. Con lui Heads or Tails e Te la lascio
## qui. È un pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect
## Quanto si allontana il prossimo aculeo dal nemico di prima.
const NEXT_FROM: float = 0.05

var _squad: Squad
var _offered: Dictionary[int, bool] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.DECOY else null


func reset(m: int = -1) -> void:
	for k: int in _offered.keys():
		if m == -1 or k == m:
			_take_back(k)


func _take_back(m: int) -> void:
	_offered.erase(m)
	_squad.head_gone.emit(m)


func advance(sim_delta: float) -> void:
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		if not _squad._is_down(m):
			_squad._gauges.rise(m, sim_delta / gauge.seconds_each)
		if not _squad._stands(m):
			if _offered.has(m):
				_take_back(m)
			continue
		_offered[m] = true
		_squad.head_offered.emit(m, _squad._world_positions[m], gauge.radius, floori(_squad._gauges.value(m) + 0.001), _sting(m, gauge), _squad._stat_multiplier(m, MonsterData.Stat.AFFINITY))


# Quanto si fa male chi la morde.
func _sting(m: int, gauge: GaugeData) -> float:
	return _squad._base_damage(m) * gauge.weight_damage


## L'hanno morsa count volte.
func bitten(m: int, count: int) -> void:
	if gauge_of(m) != null:
		_squad._gauges.gain(m, -count)


## Ci è finito il colpo di un élite.
func struck(m: int) -> void:
	var gauge: GaugeData = gauge_of(m)
	if gauge != null:
		_squad._gauges.gain(m, -gauge.elite_worth)
		_squad.deed_done.emit(&"HEAD_BITES", gauge.elite_worth, m)
		_squad.deed_done.emit(&"HEAD_ELITE_BITES", 1, m)


## Ha bevuto: ne ricrescono count.
func watered(m: int, count: int) -> void:
	if gauge_of(m) != null:
		_squad._gauges.rise(m, count)


## La mossa move del mostro owner parte da at: l'Acqua di un compagno rimette intera la testa; Heads or Tails
## apre il fiore, e alla fine la testa torna.
func launched(owner: int, move: TechniqueData, at: Vector2) -> void:
	if move.lure_radius > 0.0:
		_squad.flower_opened.emit(owner, at, move.lure_radius, move.fuse_seconds)
		if owner != _squad._ridden:
			# Aspetta lì che arrivino.
			_squad._held[owner] = 1
			_squad._surface_left[owner] = move.fuse_seconds + 0.3
	if move.refills_to > 0.0 and gauge_of(owner) != null:
		_squad._gauges._put(owner, maxf(_squad._gauges.value(owner), _squad._gauges.usual(owner) * move.refills_to))
	for m: int in _squad.monsters.size():
		if m != owner and gauge_of(m) != null and is_water(move) and _squad._stands(m):
			_squad._gauges._put(m, _squad._gauges.usual(m))


static func is_water(move: TechniqueData) -> bool:
	return move.type != null and move.type.element_state == TypeData.ElementState.SLOW


## Spine: tre aculei, sui tre nemici più vicini al domatore. Il primo che ha preso (INF = nessuno).
func shoot(m: int, data: MonsterData, reach: float) -> Vector2:
	var first: Vector2 = _squad._fruits.aim(m, data, _squad._tamer_pos, reach)
	if not first.is_finite():
		return first
	if _squad._fruits.recipe(m) != null:
		_shoot_fruits(m, data, first)
		return first
	var spot: Vector2 = first
	for k: int in data.base_attack_hits:
		var spine: AttackInfo = _squad._base_attack(m, data)
		spine.single_target = true
		_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, spot, spot, data.base_attack_radius, spine)
		spot = _squad.horde.nearest_enemy_position(_squad._tamer_pos, reach, spot.distance_to(_squad._tamer_pos) + NEXT_FROM)
		if not spot.is_finite():
			break
	return first


# Coi frutti: tre spine lo stesso, su tre nemici diversi.
func _shoot_fruits(m: int, data: MonsterData, first: Vector2) -> void:
	var tamer: Vector2 = _squad._tamer_pos
	var masked: bool = _squad._fruits.is_masked(m)
	_squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, tamer, first, data.base_attack_radius)
	var spot: Vector2 = first
	for k: int in range(1, 1 if masked else data.base_attack_hits):
		var next: Vector2 = _squad.horde.nearest_enemy_position(tamer, _squad._fruits.sight(m, data.base_attack_range * _squad._stat_multiplier(m, MonsterData.Stat.REACH)), spot.distance_to(tamer) + NEXT_FROM)
		if not next.is_finite():
			return
		spot = next
		_squad._fruits.fire_second(m, tamer, spot, data.base_attack_radius)


## Il mostro m esce dal punto at: con la passiva la testa resta lì.
func leaves(m: int, at: Vector2) -> void:
	# È già fuori: la passiva conta lo stesso.
	var passive: PassiveData = _squad._passives[m] if _squad._inborn.has(m, Effect.LEFT_BEHIND) else null
	var bites: int = floori(_squad._gauges.value(m) + 0.001) if gauge_of(m) != null else 0
	if passive == null or bites <= 0 or _squad._is_down(m):
		return
	_squad.head_left.emit(m, at, bites, passive)
	_squad._gauges._put(m, 0.0)


func note_for(owner: int, move: TechniqueData) -> String:
	if move.refills_to > 0.0 and gauge_of(owner) != null:
		return "la testa finta ha preso %d morsi" % _squad._gauges.missing(owner)
	if is_water(move):
		for m: int in _squad.monsters.size():
			if m != owner and gauge_of(m) != null and _squad._stands(m) and not _squad._gauges.is_full(m):
				return "%s beve: la testa finta torna intera" % _squad.monsters[m].name_at(_squad._stage[m])
	return ""
