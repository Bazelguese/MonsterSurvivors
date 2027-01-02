class_name SquadPouch
extends RefCounted
## La fregata (GaugeData.Fill.POUCH): la picchiata, quello che ha in gola, e Cough It Up che lo sputa tutto. Con lei
## Dorme in volo e Passamano. Chi cade e cosa aveva addosso lo sa l'orda (HordePouch). È un pezzo della Squadra: i
## segnali sono i suoi.

const Effect := PassiveData.Effect

var _squad: Squad
var _types: Dictionary[int, Array] = {}
var _known: Dictionary[int, bool] = {}
var _aimed: Vector2 = Vector2.INF
## Lo stato lasciato dalla mossa subito prima, nella raffica in corso (null = nessuno).
var _last: TypeData


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.POUCH else null


func reset(m: int = -1) -> void:
	_last = null
	for k: int in _known.keys():
		if m == -1 or k == m:
			_known.erase(k)
			_types.erase(k)
			_squad.pouch_gone.emit(k)


## Quello che il mostro m ha in gola, dal più vecchio.
func of(m: int) -> Array[TypeData]:
	var out: Array[TypeData] = []
	out.assign(_types.get(m, []))
	return out


func advance(_sim_delta: float) -> void:
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		var pouch: HordePouch.Pouch = HordePouch.Pouch.new()
		if _squad._stands(m):
			pouch.at = _squad._world_positions[m]
		elif _squad._is_out(m) and not _squad._is_down(m) and _squad._inborn.has(m, Effect.SLEEPS_ON_WING):
			pouch.at = _squad._tamer_pos
		pouch.reach = gauge.radius
		pouch.most = roundi(_squad._gauges.usual(m))
		pouch.element = _squad.monsters[m].primary_type
		pouch.spills = _squad._inborn.with(m, Effect.OVERFLOWS) != null
		pouch.affinity = _squad._stat_multiplier(m, MonsterData.Stat.AFFINITY)
		_known[m] = true
		_squad.pouch_placed.emit(m, pouch)


func told(m: int, types: Array[TypeData]) -> void:
	_types[m] = types
	_squad._gauges._put(m, types.size())


# --- La picchiata ----------------------------------------------------------------------

## Picchiata: da sopra il domatore, su chi ha più stati. Verso dove (INF = nessuno).
func dive(m: int, data: MonsterData, origin: Vector2, reach: float) -> Vector2:
	var stays: bool = _squad._charges.stays_put(m)
	_aimed = Vector2.INF
	_squad.stoop_wanted.emit(m, origin if stays else _squad._tamer_pos, _squad._fruits.sight(m, SquadCharges.CLOSE_REACH if stays else reach))
	var at: Vector2 = _aimed
	var made: FruitRecipe = _squad._fruits.recipe(m)
	if made != null and _squad._charges.stays_home(made):
		at = at if at.is_finite() else _squad._fruits.aim(m, data, origin, reach)
		if at.is_finite():
			_squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, origin, at, data.base_attack_radius * _squad._stat_multiplier(m, MonsterData.Stat.AREA))
		return at
	if not at.is_finite() or not _squad._charges.lunge(m, at, _peck.bind(m, data, at), SquadCharges.SWOOP_SHORT):
		return Vector2.INF
	return at


func aimed(_m: int, at: Vector2) -> void:
	_aimed = at


# È arrivata: prende chi c'è adesso, al più tanti quanti ne dicono i dati.
func _peck(m: int, data: MonsterData, at: Vector2) -> void:
	var radius: float = data.base_attack_radius * _squad._stat_multiplier(m, MonsterData.Stat.AREA)
	var near: Vector2 = _squad.horde.nearest_enemy_position(at, radius + SquadCharges.SHORT_OF)
	var made: FruitRecipe = _squad._fruits.recipe(m)
	if made != null and made.beam:
		return  # l'ha mangiato mentre scendeva: adesso c'è il raggio
	if not near.is_finite() and made != null and _squad._fruits.flies(m, made):
		near = at  # un colpo che vola parte lo stesso
	if not near.is_finite() or _squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, _squad._world_positions[m], near, radius):
		return
	var blow: AttackInfo = _squad._base_attack(m, data)
	blow.most_struck = data.base_attack_hits
	_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, near, near, radius, blow)


# --- Le mosse --------------------------------------------------------------------------

# Lo stato che la mossa lascia, se in gola serve (null = no).
func _left_by(m: int, move: TechniqueData) -> TypeData:
	return move.type if move != null and move.element_state() != TypeData.ElementState.NONE and move.type != _squad.monsters[m].primary_type else null


## La mossa del mostro m sta partendo. Passamano: prima prende lo stato di quella subito prima; Cough It Up sputa
## tutto quello che ha in gola.
func lend(m: int, move: TechniqueData, before: Dictionary) -> void:
	if gauge_of(m) != null:
		if _last != null and _squad._burst_launched > 1 and _last != _squad.monsters[m].primary_type and _squad._inborn.with(m, Effect.PASS_ALONG) != null:
			_squad.state_gulped.emit(m, _last)
		if move.spits_states:
			before["spat"] = [] as Array[TypeData]
			move.spat = of(m)
	_last = move.type if move.element_state() != TypeData.ElementState.NONE else null


## La mossa del mostro m è partita da a a b.
func launched(m: int, move: TechniqueData, a: Vector2, b: Vector2) -> void:
	if move.carries_loot:
		_squad.loot_carried.emit(a, b, move.width)
	if move.spits_states and gauge_of(m) != null:
		_squad.pouch_emptied.emit(m)


## Nella previsione: dopo la mossa before (null = è la prima), quanti ne avrà in gola il mostro m.
func foresee(m: int, before: TechniqueData, held: Dictionary) -> void:
	if before == null or gauge_of(m) == null or _squad._inborn.with(m, Effect.PASS_ALONG) == null:
		return
	var type: TypeData = _left_by(m, before)
	if type != null and not of(m).has(type):
		held[m] = minf(held.get(m, _squad._gauges.value(m)) + 1.0, _squad._gauges.usual(m))


func note_for(m: int, move: TechniqueData, before: TechniqueData) -> String:
	if gauge_of(m) == null or not move.spits_states:
		return ""
	var names: PackedStringArray = PackedStringArray()
	for type: TypeData in of(m):
		names.append(type.display_name)
	if before != null and _squad._inborn.with(m, Effect.PASS_ALONG) != null and _left_by(m, before) != null and not names.has(before.type.display_name) and names.size() < roundi(_squad._gauges.usual(m)):
		names.append(before.type.display_name)
	return "in gola: %s" % ", ".join(names) if not names.is_empty() else "la gola è vuota"
