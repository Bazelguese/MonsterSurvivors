class_name SquadWakes
extends RefCounted
## Il calamaro volante (GaugeData.Fill.WAKES): attraversa il campo passando sopra al domatore, e lascia una
## scia. Con lui Fly-by-Night, Vento in poppa, Sparisce nel nero e In stormo. Le scie le tiene l'orda
## (HordeWakes). È un pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect
## Quanto oltre la sua portata può restare lontano dal domatore prima di seguirlo, e quanto in fretta lo segue.
const LEASH: float = 1.25
const DRIFT: float = 9.0
## Più vicino di così al domatore non c'è una direzione: tiene quella di prima.
const OVER_HIM: float = 0.8
## Quanto può cambiare la strada per passare dove sono in tanti.
const BEND: float = deg_to_rad(22.0)

class Flight:
	var from: Vector2
	var to: Vector2
	var at: Vector2
	var blow: AttackInfo
	var fresh: bool = true
	## Coi frutti il taglio è il loro: arriva tutto insieme, quando passa a metà strada.
	var lands: Array[Callable] = []

var _squad: Squad
var _flights: Dictionary[int, Flight] = {}
var _perch: Dictionary[int, Vector2] = {}
var _way: Dictionary[int, Vector2] = {}
var _rest: Dictionary[int, float] = {}
## Col raggio acceso: fra quanto attraversa di nuovo.
var _lit_rest: Dictionary[int, float] = {}
## Le scie in campo, come le dice l'orda.
var wakes: Array[HordeWakes.Wake] = []
## Chi sta dentro una scia di chi ha Vento in poppa: mostro -> [verso, passiva].
var _blown: Dictionary[int, Array] = {}
var _look_in: float = 0.0


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.WAKES else null


func reset(m: int = -1) -> void:
	for memory: Dictionary in [_flights, _perch, _way, _rest, _lit_rest, _blown]:
		for k: int in memory.keys():
			if m == -1 or k == m:
				memory.erase(k)
	if m != -1 and m < _squad.monsters.size():
		_squad.wakes_left.emit(m)


func is_flying(m: int) -> bool:
	return _flights.has(m)


# --- La traversata ------------------------------------------------------------

func _reach(m: int) -> float:
	return _squad.monsters[m].base_attack_range * _squad._stat_multiplier(m, MonsterData.Stat.REACH)


## CROSS_OVER: vola, o aspetta dove si è posato. Lo scostamento dal domatore.
func fly(m: int, data: MonsterData, sim_delta: float) -> Vector2:
	var tamer: Vector2 = _squad._tamer_pos
	var at: Vector2 = tamer + _squad._offsets[m]
	var flight: Flight = _flights.get(m)
	if flight != null and flight.at.distance_to(at) > 1.5:
		# Una mossa l'ha portato altrove.
		_flights.erase(m)
		_perch[m] = at
		flight = null
	if flight != null:
		var before: Vector2 = flight.at
		flight.at = before.move_toward(flight.to, _squad._move_speed(m) * sim_delta)
		if flight.blow != null:
			_squad.crossing_moved.emit(m, before, flight.at, _width(m), flight.blow, flight.fresh)
		elif flight.at.distance_to(flight.to) <= flight.from.distance_to(flight.to) * 0.5:
			for land: Callable in flight.lands:
				land.call()
			flight.lands.clear()
		flight.fresh = false
		if flight.at.distance_to(flight.to) < 0.05:
			_flights.erase(m)
			_perch[m] = flight.to
		return flight.at - tamer
	var perch: Vector2 = _perch.get(m, at)
	if perch.distance_to(at) > 1.5:
		perch = at
	if _crosses_lit(m, data, at, sim_delta):
		return at - tamer
	var tied: Vector2 = tamer + (perch - tamer).limit_length(_reach(m) * LEASH)
	perch = perch.move_toward(tied, DRIFT * sim_delta) if perch.distance_to(tied) < 6.0 else tied
	_perch[m] = perch
	return perch - tamer


# Col raggio di Susinferno non ci sono più attacchi che lo fanno partire: attraversa da sé col passo di
# sempre, e il raggio resta acceso e viene con lui.
func _crosses_lit(m: int, data: MonsterData, at: Vector2, sim_delta: float) -> bool:
	var made: FruitRecipe = _squad._fruits.recipe(m)
	if made == null or not made.beam:
		_lit_rest.erase(m)
		return false
	_lit_rest[m] = _lit_rest.get(m, 0.0) - sim_delta
	if _lit_rest[m] > 0.0 or not cross(m, data, at, _reach(m)).is_finite():
		return false
	_lit_rest[m] = _squad._fruits.between(m)
	return true


func _width(m: int) -> float:
	return _squad.monsters[m].base_attack_width * _squad._stat_multiplier(m, MonsterData.Stat.AREA)


# Il colpo dei frutti aspetta che il mostro passi; un fantasma, che ripete dopo, colpisce subito.
func _carry(_from: Vector2, _spots: PackedVector2Array, _size: float, land: Callable, m: int, flight: Flight) -> void:
	if _flights.get(m) == flight and flight.at == flight.from:
		flight.lands.append(land)
	else:
		land.call()


## Traversata: parte verso l'altro lato, sopra al domatore. Dove arriva (INF = non è il momento).
func cross(m: int, data: MonsterData, origin: Vector2, reach: float) -> Vector2:
	if _flights.has(m):
		return Vector2.INF
	var foe: Vector2 = _squad._fruits.aim(m, data, _squad._tamer_pos, reach * 1.6)
	if not foe.is_finite():
		return foe
	if m == _squad._ridden:
		# In sella non attraversa: taglia davanti a sé.
		var end: Vector2 = origin + _squad._direction_to(origin, foe) * reach
		if not _squad._fruits.fire_area(m, TechniqueData.Shape.LINE, origin, end, _width(m)):
			_squad.crossing_moved.emit(m, origin, end, _width(m), _squad._base_attack(m, data), true)
		_leave_wake(m, origin, end, 26.0)
		return end
	var way: Vector2 = _squad._tamer_pos - origin
	way = way.normalized() if way.length() > OVER_HIM else _way.get(m, Vector2.RIGHT)
	var crowd: Vector2 = _squad._densest_group if _squad._densest_group.is_finite() else foe
	if crowd.distance_to(origin) > 0.5:
		way = way.rotated(clampf(way.angle_to(crowd - origin), -BEND, BEND))
	_way[m] = way
	var to: Vector2 = origin + way * (maxf(origin.distance_to(_squad._tamer_pos), reach * 0.5) + reach)
	to = _squad._tamer_pos + (to - _squad._tamer_pos).limit_length(reach)
	to = _squad._run_end(m, origin, to)
	if origin.distance_to(to) < 1.0:
		return Vector2.INF
	var flight: Flight = Flight.new()
	flight.from = origin
	flight.at = origin
	flight.to = to
	var made: FruitRecipe = _squad._fruits.recipe(m)
	flight.blow = _squad._base_attack(m, data) if made == null else null
	_flights[m] = flight
	if made != null and not made.beam:
		_squad._fruits.fire_area(m, TechniqueData.Shape.LINE, origin, foe if _squad._fruits.flies(m, made) else to, _width(m), 1.0, 1.0, _carry.bind(m, flight))
	_leave_wake(m, origin, to, _squad._move_speed(m))
	_squad.deed_done.emit(&"CROSSINGS", 1, m)
	return to


func _new_wake(m: int, a: Vector2, b: Vector2, speed: float) -> HordeWakes.Wake:
	var gauge: GaugeData = gauge_of(m)
	var wake: HordeWakes.Wake = HordeWakes.Wake.new()
	wake.owner = m
	wake.a = a
	wake.b = b
	wake.width = gauge.radius * _squad._stat_multiplier(m, MonsterData.Stat.AREA)
	wake.roll = gauge.roll
	wake.haste = gauge.haste_each
	wake.left = gauge.hold_seconds
	wake.total = gauge.hold_seconds
	wake.speed = speed
	wake.affinity = _squad._stat_multiplier(m, MonsterData.Stat.AFFINITY)
	return wake


func _whirl_blow(m: int) -> AttackInfo:
	var blow: AttackInfo = _squad._base_attack(m, _squad.monsters[m])
	blow.damage *= gauge_of(m).weight_damage
	return blow


func _leave_wake(m: int, a: Vector2, b: Vector2, speed: float) -> void:
	_squad.wake_dropped.emit(_new_wake(m, a, b, speed), roundi(_squad._gauges.usual(m)), gauge_of(m), _whirl_blow(m))


func counted(m: int, count: int) -> void:
	if gauge_of(m) != null:
		_squad._gauges._put(m, count)


# --- Chi ci sta dentro --------------------------------------------------------

func told(now: Array[HordeWakes.Wake]) -> void:
	wakes = now


# La scia in cui sta at (null = nessuna).
func _wake_at(at: Vector2) -> HordeWakes.Wake:
	for wake: HordeWakes.Wake in wakes:
		if Geometry2D.get_closest_point_to_segment(at, wake.a, wake.end()).distance_to(at) <= wake.width + 0.3:
			return wake
	return null


## Quanto più in fretta attacca il mostro i: il vento lo spinge.
func haste(i: int) -> float:
	if wakes.is_empty():
		return 1.0
	var wake: HordeWakes.Wake = _wake_at(_squad._world_positions[i])
	return 1.0 + wake.haste if wake != null else 1.0


func advance(sim_delta: float) -> void:
	for m: int in _rest.keys():
		_rest[m] -= sim_delta
		if _rest[m] <= 0.0:
			_rest.erase(m)
	_look_in -= sim_delta
	if _look_in > 0.0:
		return
	_look_in = 0.25
	var blown: Dictionary[int, Array] = {}
	for i: int in _squad.monsters.size() if not wakes.is_empty() else 0:
		var wake: HordeWakes.Wake = _wake_at(_squad._world_positions[i]) if _squad._stands(i) else null
		var passive: PassiveData = _squad._inborn.with(wake.owner, Effect.TAILWIND) if wake != null and wake.owner < _squad.monsters.size() and i != wake.owner else null
		if passive != null:
			blown[i] = [wake.way, passive]
	var changed: bool = blown.keys() != _blown.keys()
	var before: Dictionary[int, Array] = _blown
	_blown = blown
	if changed:
		for i: int in _squad.monsters.size():
			if blown.has(i) != before.has(i):
				_squad._refresh_monster(i)


## Vento in poppa: quanto più lontano arrivano le mosse del mostro i.
func reach_of(i: int) -> float:
	return 1.0 + (_blown[i][1] as PassiveData).bonus if _blown.has(i) else 1.0


## La mossa di chi è nel vento spinge nel suo verso.
func rides(m: int, rider: HordeRiders.Rider) -> void:
	if _blown.has(m):
		rider.wind = (_blown[m][0] as Vector2) * (_blown[m][1] as PassiveData).multiplier


# --- Le mosse e le passive ----------------------------------------------------

## La mossa move del mostro owner parte da a a b: Fly-by-Night lascia la scia nera; con In stormo il calamaro
## parte accanto a chi si sposta.
func launched(owner: int, move: TechniqueData, a: Vector2, b: Vector2) -> void:
	if move.dark_wake_seconds > 0.0 and gauge_of(owner) != null:
		var wake: HordeWakes.Wake = _new_wake(owner, a, b, maxf(move.dash_speed, 10.0))
		wake.width *= move.dark_wake_width
		wake.left = move.dark_wake_seconds
		wake.total = move.dark_wake_seconds
		wake.dark = true
		wake.slow = move.slow_fraction
		_squad.wake_dropped.emit(wake, roundi(_squad._gauges.usual(owner)), gauge_of(owner), _whirl_blow(owner))
	if not Squad._moves_monster(move):
		return
	for m: int in _squad.monsters.size():
		var passive: PassiveData = _squad._inborn.with(m, Effect.IN_FLOCK) if m != owner and gauge_of(m) != null else null
		if passive == null or m == _squad._ridden or _squad._held[m] == 1:
			continue
		var from: Vector2 = _squad._hold_position[owner] if move.shape == TechniqueData.Shape.CIRCLE or move.shape == TechniqueData.Shape.NO_AIM else a
		var to: Vector2 = b if move.shape == TechniqueData.Shape.LINE else a
		if from.distance_to(to) < 1.0:
			to = from + from.direction_to(_squad._densest_group if _squad._densest_group.is_finite() else from + Vector2.RIGHT) * _reach(m) * 0.6
		var side: Vector2 = from.direction_to(to).orthogonal() * passive.radius
		if (_squad._world_positions[m] - from).dot(side) < 0.0:
			side = -side
		_flights.erase(m)
		_squad._hold_position[m] = _squad._world_positions[m]
		_squad._start_dash(m, to + side, 26.0)
		_leave_wake(m, from + side, _squad._dash_target[m], 26.0)


## Il mostro m esce dal punto at, o un élite l'ha appena preso: sparisce nel nero.
func vanishes(m: int, at: Vector2) -> void:
	_flights.erase(m)
	var passive: PassiveData = _squad._passives[m] if gauge_of(m) != null and _squad._inborn.has(m, Effect.INTO_THE_BLACK) else null
	if passive == null or _rest.has(m) or _squad._is_down(m):
		return
	_rest[m] = passive.interval
	_squad.ink_left.emit(m, at, passive.radius, passive.seconds)


func note_for(m: int, move: TechniqueData) -> String:
	if move.effect == TechniqueData.Effect.STORM and gauge_of(m) != null:
		var cuts: int = 0
		var own: Array = wakes.filter(func(wake: HordeWakes.Wake) -> bool: return wake.owner == m)
		for k: int in own.size():
			for j: int in k:
				cuts += int(HordeWakes.crossing(own[k], own[j]).is_finite())
		return "%d sci%s, %d incroc%s" % [own.size(), "a" if own.size() == 1 else "e", cuts, "io" if cuts == 1 else "i"]
	if _blown.has(m):
		return "nel vento: arriva più lontano"
	return ""
