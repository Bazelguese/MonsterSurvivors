class_name SquadHoles
extends RefCounted
## La vespa (GaugeData.Fill.HOLES): la stoccata sempre sullo stesso nemico, il volo di ritorno di Straight to the
## Point, e l'ago che resta (Ago lasciato). I fori li tiene l'orda (HordeHoles). È un pezzo della Squadra: i segnali
## sono i suoi.

const Effect := PassiveData.Effect
## Di quanto può essersi spostato chi sta pungendo mentre lei arriva.
const CATCH_MORE: float = 2.0

var _squad: Squad
var _told: Dictionary[int, Array] = {}
## Dove punge adesso (lo dice subito l'orda; INF = nessuno).
var _aimed: Vector2 = Vector2.INF
## Chi deve rifare la strada al contrario: [dove, a che velocità].
var _back: Dictionary[int, Array] = {}
## Chi è fuori dal campo.
var _away: Dictionary[int, bool] = {}
## I fori sul campo, come li dice l'orda.
var marks: Array[Array] = []


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.HOLES else null


## Se in squadra c'è chi fora.
func is_on() -> bool:
	return not _told.is_empty()


func reset(m: int = -1) -> void:
	for k: int in _told.keys():
		if m == -1 or k == m:
			_told.erase(k)
			_back.erase(k)
			_away.erase(k)
			_squad.needle_gone.emit(k)


func advance(_sim_delta: float) -> void:
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		_teach(m, gauge)
		if _back.has(m) and _squad._dashing[m] == 0:
			var way: Array = _back[m]
			_back.erase(m)
			if _squad._stands(m):
				_squad._hold_position[m] = _squad._world_positions[m]
				_squad._start_dash(m, way[0], way[1])


# Come punge adesso: lo dice all'orda quando cambia.
func _teach(m: int, gauge: GaugeData) -> void:
	var needs: int = gauge.threads[clampi(_squad._stage[m], 0, gauge.threads.size() - 1)]
	var now: Array = [needs, gauge.reach * _squad._stat_multiplier(m, MonsterData.Stat.REACH), gauge.radius * _squad._stat_multiplier(m, MonsterData.Stat.AREA)]
	if _told.get(m, []) == now:
		return
	_told[m] = now
	var needle: HordeHoles.Needle = HordeHoles.Needle.new()
	needle.needs = needs
	needle.elite_needs = needs * gauge.elite_worth
	needle.uses = gauge.per_enemy
	needle.elite_uses = gauge.per_elite
	needle.reach = now[1]
	needle.radius = now[2]
	needle.share = gauge.weight_damage
	_squad.needle_taught.emit(m, needle)


# --- La stoccata ----------------------------------------------------------------

## Stoccata: si lancia su chi sta pungendo, e torna. Verso dove (INF = nessuno).
func stab(m: int, data: MonsterData, origin: Vector2, reach: float) -> Vector2:
	var made: FruitRecipe = _squad._fruits.recipe(m)
	var at: Vector2 = _ask(m, origin, _squad._fruits.sight(m, SquadCharges.CLOSE_REACH if _squad._charges.stays_put(m) else reach))
	if made != null and _squad._charges.stays_home(made):
		at = at if at.is_finite() else _squad._fruits.aim(m, data, origin, reach)
		if at.is_finite():
			_squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, origin, at, data.base_attack_radius * _squad._stat_multiplier(m, MonsterData.Stat.AREA))
		return at
	if not at.is_finite() or not _squad._charges.lunge(m, at, _sting.bind(m, data, reach, at)):
		return Vector2.INF
	return at


func _ask(m: int, from: Vector2, reach: float) -> Vector2:
	_aimed = Vector2.INF
	_squad.stab_wanted.emit(m, from, reach)
	return _aimed


func aimed(_m: int, at: Vector2) -> void:
	_aimed = at


# È arrivata: punge chi c'è adesso.
func _sting(m: int, data: MonsterData, reach: float, aimed_at: Vector2) -> void:
	var made: FruitRecipe = _squad._fruits.recipe(m)
	if made != null and made.beam:
		return  # l'ha mangiato mentre volava: adesso c'è il raggio
	var at: Vector2 = _ask(m, _squad._world_positions[m], _squad._fruits.sight(m, reach) + CATCH_MORE)
	if not at.is_finite() and made != null and _squad._fruits.flies(m, made):
		at = aimed_at  # un colpo che vola parte lo stesso
	if not at.is_finite():
		return
	if _squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, _squad._world_positions[m], at, data.base_attack_radius * _squad._stat_multiplier(m, MonsterData.Stat.AREA)):
		return
	var blow: AttackInfo = _squad._base_attack(m, data)
	blow.single_target = true
	blow.pricks = 1
	_squad.base_area_attack_fired.emit(TechniqueData.Shape.CIRCLE, at, at, data.base_attack_radius * _squad._stat_multiplier(m, MonsterData.Stat.AREA), blow)


# --- Le mosse --------------------------------------------------------------------

## La mossa del mostro m porta con sé da dove parte: serve a sapere da che parte esce.
func rides(m: int, rider: HordeRiders.Rider, origin: Vector2) -> void:
	for k: int in _told:
		if k != m:
			rider.from = origin


## Straight to the Point ha preso un élite già forato: rifà la strada.
func retrace(m: int, to: Vector2, speed: float) -> void:
	if gauge_of(m) != null:
		_back[m] = [to, speed]


func is_retracing(m: int) -> bool:
	return _back.has(m)


func leaves(m: int) -> void:
	_back.erase(m)
	if gauge_of(m) != null:
		_away[m] = true
		_squad.needle_out.emit(m, _squad._inborn.has(m, Effect.NEEDLE_LEFT) and not _squad._is_down(m))


func entered(m: int) -> void:
	if _away.erase(m):
		_squad.needle_back.emit(m)


func note_for(m: int, move: TechniqueData) -> String:
	if move.holed_damage != 1.0 and gauge_of(m) != null:
		var many: int = marks.filter(func(mark: Array) -> bool: return mark[2] >= 1.0).size()
		return "nessuno è già forato" if many == 0 else "%d già forat%s: x%s, e a terra" % [many, "o" if many == 1 else "i", String.num(move.holed_damage, 1).trim_suffix(".0")]
	return ""
