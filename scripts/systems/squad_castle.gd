class_name SquadCastle
extends RefCounted
## Il granchio scultore (GaugeData.Fill.CASTLE): il castello di sabbia che viene su un piano alla volta dove il domatore si
## ferma, le palline che ne partono, quando crolla. Con lui Castles in the Air, Buon materiale, Materiale di recupero e
## Il ritratto. Chi ci sbatte lo conta l'orda (HordeCastle). È un pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect
## Quanto lontano dal domatore viene su, e fin dove guarda da che parte stanno i nemici.
const AWAY: float = 2.4
const LOOK: float = 16.0
## Di cosa è fatto.
enum Stuff { SAND, WET, GLASS }

class Castle:
	var at: Vector2 = Vector2.ZERO
	## Da quanto cresce il piano dopo, e fra quanto parte la prossima pallina.
	var grown: float = 0.0
	var shot_in: float = 0.0
	## Lanciato: per quanto aspetta che il domatore arrivi.
	var waits: float = 0.0
	var stuff: Stuff = Stuff.SAND
	## È già stato finito una volta; ha la statua in cima, o l'ha già avuta.
	var done: bool = false
	var statue: bool = false

## Il castello in volo: da dove, dove cade, quanto manca, quanto ci mette, quanti piani aveva.
class Flight:
	var from: Vector2 = Vector2.ZERO
	var to: Vector2 = Vector2.ZERO
	var left: float = 0.0
	var total: float = 0.1
	var floors: int = 0

var _squad: Squad
var castles: Dictionary[int, Castle] = {}
var flights: Dictionary[int, Flight] = {}
## Dov'era il domatore quando il primo piano ha cominciato a crescere, e da quanto cresce.
var _anchor: Dictionary[int, Vector2] = {}
var _wait: Dictionary[int, float] = {}
var _tended: Dictionary[int, bool] = {}


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.CASTLE else null


func reset(m: int = -1) -> void:
	for k: int in _tended.keys():
		if m == -1 or k == m:
			_raze(k)
			_tended.erase(k)
			_squad.works_dropped.emit(k)
	for memory: Dictionary in [flights, _anchor, _wait]:
		for k: int in memory.keys():
			if m == -1 or k == m:
				memory.erase(k)


func floors(m: int) -> int:
	return floori(_squad._gauges.value(m) + 0.001) if castles.has(m) else 0


# --- Il tempo -----------------------------------------------------------------

func advance(sim_delta: float) -> void:
	var spots: Array[Array] = []
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		if not _squad._stands(m):
			if _tended.has(m):
				reset(m)
			continue
		_tended[m] = true
		if sim_delta > 0.0:
			_fly(m, gauge, sim_delta)
			_build(m, gauge, sim_delta)
			_shoot(m, gauge, sim_delta)
		_tell(m, gauge)
		if castles.has(m):
			spots.append([m, castles[m].at, gauge.radius])
	if not spots.is_empty() or _told:
		_squad.castles_told.emit(spots)
	_told = not spots.is_empty()
	_show()


var _told: bool = false


func _fly(m: int, gauge: GaugeData, sim_delta: float) -> void:
	var flight: Flight = flights.get(m)
	if flight == null:
		return
	flight.left -= sim_delta
	if flight.left <= 0.0:
		flights.erase(m)
		_raise(m, gauge, _squad._free_place(flight.to, false))
		castles[m].waits = gauge.wait_seconds


# Il piano dopo cresce finché il domatore resta lì; se va lontano il castello si sbriciola.
func _build(m: int, gauge: GaugeData, sim_delta: float) -> void:
	if flights.has(m):
		return
	var tamer: Vector2 = _squad._tamer_pos
	var castle: Castle = castles.get(m)
	if castle == null:
		if not _anchor.has(m) or _anchor[m].distance_to(tamer) > gauge.reach:
			_anchor[m] = tamer
			_wait[m] = 0.0
		_wait[m] += sim_delta
		if _wait[m] >= gauge.seconds_each:
			_raise(m, gauge, _site(m, tamer))
			_squad.deed_done.emit(&"FLOORS_BUILT", 1, m)
		return
	if castle.at.distance_to(tamer) > gauge.reach:
		castle.waits -= sim_delta
		if castle.waits <= 0.0:
			_raze(m)
		return
	castle.waits = 0.0
	if _squad._gauges.is_full(m):
		castle.grown = 0.0
		return
	castle.grown += sim_delta
	if castle.grown >= gauge.seconds_each:
		castle.grown = 0.0
		grow(m)


# Dove viene su: accanto al domatore, dalla parte dei nemici.
func _site(m: int, tamer: Vector2) -> Vector2:
	var near: Vector2 = _squad.horde.nearest_enemy_position(tamer, LOOK) if _squad.horde != null else Vector2.INF
	var way: Vector2 = near - tamer if near.is_finite() else _squad._world_positions[m] - tamer
	return _squad._free_place(tamer + (way.normalized() if way.length_squared() > 0.01 else Vector2.DOWN) * AWAY, false)


# Un castello nuovo in at, col suo primo piano.
func _raise(m: int, gauge: GaugeData, at: Vector2) -> void:
	var castle: Castle = Castle.new()
	castle.at = at
	castle.shot_in = gauge.shot_seconds
	castles[m] = castle
	_anchor.erase(m)
	_squad._gauges._put(m, 1.0)
	_squad.castle_raised.emit(m, at, gauge.radius)
	_finished(m)


## Al castello di m cresce un piano.
func grow(m: int) -> void:
	if not castles.has(m) or _squad._gauges.is_full(m):
		return
	_squad._gauges._put(m, floors(m) + 1.0)
	_squad.deed_done.emit(&"FLOORS_BUILT", 1, m)
	_finished(m)


func _finished(m: int) -> void:
	var castle: Castle = castles[m]
	if castle.done or not _squad._gauges.is_full(m):
		return
	castle.done = true
	castle.statue = _squad._inborn.has(m, Effect.PORTRAIT)
	_squad.deed_done.emit(&"CASTLES_DONE", 1, m)


## Al castello di m crolla un piano: tanti ci hanno sbattuto, o l'ha colpito un élite.
func lose(m: int) -> void:
	if not castles.has(m):
		return
	var left: int = floors(m) - 1
	SquadSights.note(_squad.sights.crumbles, [castles[m].at, left])
	if left <= 0:
		_raze(m)
	else:
		castles[m].grown = 0.0
		castles[m].statue = false
		_squad._gauges._put(m, left)


func statue_seen(m: int) -> void:
	if castles.has(m):
		castles[m].statue = false


# Non c'è più.
func _raze(m: int) -> void:
	if castles.has(m):
		SquadSights.note(_squad.sights.crumbles, [castles[m].at, 0])
		castles.erase(m)
		_squad.castle_razed.emit(m)
	_squad._gauges._put(m, 0.0)


# Da ogni piano parte una pallina ogni tanto: una alla volta, sul nemico più vicino al castello.
func _shoot(m: int, gauge: GaugeData, sim_delta: float) -> void:
	var castle: Castle = castles.get(m)
	if castle == null:
		return
	castle.shot_in -= sim_delta
	if castle.shot_in > 0.0:
		return
	var data: MonsterData = _squad.monsters[m]
	var prey: Vector2 = _squad.horde.nearest_enemy_position(castle.at, data.base_attack_range * _squad._stat_multiplier(m, MonsterData.Stat.REACH)) if _squad.horde != null else Vector2.INF
	if not prey.is_finite():
		castle.shot_in = Squad.RETRY_INTERVAL
		return
	castle.shot_in = gauge.shot_seconds / maxi(floors(m), 1)
	_squad._lobs.toss(m, castle.at, prey, data, _squad._stat_multiplier(m, MonsterData.Stat.AREA), gauge.weight_damage)


func _tell(m: int, gauge: GaugeData) -> void:
	var works: HordeCastle.Works = HordeCastle.Works.new()
	var castle: Castle = castles.get(m)
	if castle != null:
		works.stands = true
		works.at = castle.at
		works.radius = gauge.radius
		works.bumps_each = gauge.bumps_each * (_squad._inborn.with(m, Effect.GOOD_STUFF).multiplier if castle.stuff == Stuff.WET and _squad._inborn.has(m, Effect.GOOD_STUFF) else 1.0)
		if castle.stuff == Stuff.GLASS and _squad._inborn.has(m, Effect.GOOD_STUFF):
			works.glass = _squad._base_attack(m, _squad.monsters[m])
			works.glass.damage *= _squad._inborn.with(m, Effect.GOOD_STUFF).bonus
			works.glass.leaves_mark = false
			works.glass.can_react = false
		if castle.statue:
			works.portrait = _squad._inborn.with(m, Effect.PORTRAIT)
		works.scraps = _squad._inborn.with(m, Effect.SALVAGE)
	_squad.works_tended.emit(m, works)


# --- Le mosse -----------------------------------------------------------------

## La mossa di owner parte da from e va in a-b. Buon materiale: vicino al castello, con l'acqua regge di più e col fuoco
## diventa vetro.
func used(owner: int, move: TechniqueData, from: Vector2, a: Vector2, b: Vector2) -> void:
	for m: int in castles:
		var good: PassiveData = _squad._inborn.with(m, Effect.GOOD_STUFF)
		if good == null or m == owner or move.type == null:
			continue
		var at: Vector2 = castles[m].at
		if minf(from.distance_to(at), minf(a.distance_to(at), b.distance_to(at))) > good.radius:
			continue
		if move.type.element_state == TypeData.ElementState.SLOW:
			castles[m].stuff = Stuff.WET
		elif move.type.element_state == TypeData.ElementState.BURN:
			castles[m].stuff = Stuff.GLASS


## Castles in the Air di m: il castello vola in a, e lì ne resta il primo piano.
func launched(m: int, move: TechniqueData, a: Vector2) -> void:
	if not move.throws_castle or not castles.has(m):
		return
	var flight: Flight = Flight.new()
	flight.from = castles[m].at
	flight.to = a
	flight.total = maxf(move.fuse_seconds, 0.01)
	flight.left = flight.total
	flight.floors = floors(m)
	flights[m] = flight
	castles.erase(m)
	_squad.castle_razed.emit(m)
	_squad.deed_done.emit(&"CASTLES_THROWN", 1, m)


## Pallina: sul nemico più vicino al castello, o al domatore se non c'è. Verso dove (INF = nessuno).
func pellet(m: int, data: MonsterData, origin: Vector2, reach: float, area: float) -> Vector2:
	var centre: Vector2 = castles[m].at if castles.has(m) else _squad._tamer_pos
	var prey: Vector2 = _squad._fruits.aim(m, data, centre, reach)
	if prey.is_finite() and not _squad._fruits.fire_area(m, TechniqueData.Shape.CIRCLE, origin, prey, data.base_attack_radius * area, 1.0, 1.0, _squad._lobs.carry.bind(m, data)):
		_squad._lobs.toss(m, origin, prey, data, area, 1.0)
	return prey


func note_for(m: int, move: TechniqueData, held: float) -> String:
	if not move.throws_castle or gauge_of(m) == null:
		return ""
	var high: int = floori(held + 0.001)
	if high < 1:
		return "senza castello: vale il %d%%" % roundi(move.sand_missing * 100.0)
	return "castello: %d pian%s, colpo +%d%%" % [high, "o" if high == 1 else "i", roundi(move.gauge_damage_bonus * high * 100.0)]


func _show() -> void:
	var sights: SquadSights = _squad.sights
	sights.castles.clear()
	sights.flying_castles.clear()
	for m: int in castles:
		var castle: Castle = castles[m]
		sights.castles[m] = [castle.at, floors(m), roundi(_squad._gauges.usual(m)), castle.stuff, castle.statue, castle.grown / maxf(gauge_of(m).seconds_each, 0.01)]
	for m: int in flights:
		var flight: Flight = flights[m]
		sights.flying_castles[m] = [flight.from, flight.to, 1.0 - clampf(flight.left / flight.total, 0.0, 1.0), flight.floors]
