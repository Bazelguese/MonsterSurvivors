class_name SquadPlates
extends RefCounted
## Il chitone (GaugeData.Fill.FILINGS): la limatura sulle piastre, la rotolata di Get the Ball Rolling, e le
## passive Carta vetrata, Il suo posto e Mano di lima. Le scaglie dei nemici le tiene l'orda (HordeScrapes).
## È un pezzo della Squadra: i segnali sono i suoi.

const Effect := PassiveData.Effect
## La rotolata non dura mai di più: poi lui si ferma dov'è.
const LOST: float = 10.0
## Il suo posto: quanto è larga la rotolata con cui ci torna, e che parte del danno arriva a chi è nella conca.
const HOME_WIDTH: float = 1.4
const HOME_SPEED: float = 16.0
const SHELTER: float = 0.5

class Hollow:
	var owner: int = -1
	var at: Vector2
	var radius: float = 1.6

var _squad: Squad
var hollows: Array[Hollow] = []
## Chi rotola: dov'è, e da quanto.
var _rolling: Dictionary[int, Vector3] = {}
var _guard: Dictionary[int, float] = {}
var _taught: Dictionary[int, Vector3i] = {}
var _sheltered: PackedInt32Array = PackedInt32Array()
var _tamer_in: bool = false
## Mano di lima: chi ha lanciato l'ultima mossa della raffica (-1 = nessuno).
var _last: int = -1


func _init(squad: Squad) -> void:
	_squad = squad


func gauge_of(m: int) -> GaugeData:
	var gauge: GaugeData = _squad._gauges.of(m)
	return gauge if gauge != null and gauge.fill == GaugeData.Fill.FILINGS else null


func reset(m: int = -1) -> void:
	_stop(m)
	for k: int in _taught.keys():
		if m == -1 or k == m:
			_taught.erase(k)
			_squad.scrapes_left.emit(k)
	for k: int in _guard.keys():
		if m == -1 or k == m:
			_guard.erase(k)
			_squad.trophies_worn.emit(k, 0.0)
	hollows = hollows.filter(func(hollow: Hollow) -> bool: return m != -1 and hollow.owner != m)


func advance(sim_delta: float) -> void:
	for m: int in _rolling.keys():
		_rolling[m].z += sim_delta
		if _rolling[m].z > LOST:
			_stop(m)
	for m: int in _squad.monsters.size():
		var gauge: GaugeData = gauge_of(m)
		if gauge == null:
			continue
		var needs := Vector3i(roundi(gauge.radii[clampi(_squad._stage[m], 0, gauge.radii.size() - 1)]), gauge.per_elite, gauge.elite_worth)
		if _taught.get(m, Vector3i.ZERO) != needs:
			_taught[m] = needs
			_squad.scrape_taught.emit(m, needs.x, needs.y, needs.z, gauge.crowd_damage)
		var guard: float = floorf(_squad._gauges.value(m) + 0.001) * gauge.guard_each
		if _guard.get(m, 0.0) != guard:
			_guard[m] = guard
			_squad.trophies_worn.emit(m, guard)
		var sands: PassiveData = _squad._inborn.with(m, Effect.SANDPAPER)
		if sands != null:
			var at: Vector2 = _squad._world_positions[m]
			_squad.plates_placed.emit(m, at, at.distance_to(_squad._tamer_pos) <= sands.radius)
	_shelter()


## Nemici messi a nudo dal mostro m.
func gained(m: int, count: int) -> void:
	if gauge_of(m) != null and not _squad._is_down(m):
		_squad._gauges.gain(m, count)


func knocked_out(m: int) -> void:
	if gauge_of(m) != null:
		_squad._gauges._put(m, 0.0)
	_stop(m)


## La leccata: una linea corta verso il più vicino, che ne prende pochi. Verso chi (INF = nessuno).
func lick(m: int, data: MonsterData, origin: Vector2, reach: float, area: float) -> Vector2:
	var foe: Vector2 = _squad._fruits.aim(m, data, origin, reach)
	if not foe.is_finite():
		return foe
	var end: Vector2 = origin + _squad._direction_to(origin, foe) * reach
	if not _squad._fruits.fire_area(m, TechniqueData.Shape.LINE, origin, end, data.base_attack_width * area):
		var blow: AttackInfo = _squad._base_attack(m, data)
		blow.scrapes = 1
		blow.most_struck = data.base_attack_hits
		_squad.base_area_attack_fired.emit(TechniqueData.Shape.LINE, origin, end, data.base_attack_width * area, blow)
	return foe


# --- Get the Ball Rolling -----------------------------------------------------

func is_rolling(m: int) -> bool:
	return _rolling.has(m)


func place_of(m: int) -> Vector2:
	return Vector2(_rolling[m].x, _rolling[m].y)


## Quanti rimbalzi fa con held di limatura.
static func bounces(held: float) -> int:
	return 1 + floori(held + 0.001)


func lend(m: int, move: TechniqueData, before: Dictionary) -> void:
	if move.effect == TechniqueData.Effect.ROLL:
		before["bounces"] = move.bounces
		move.bounces = bounces(_squad._gauges.value(m) if gauge_of(m) != null else 0.0)


func take_off(m: int, from: Vector2) -> void:
	_rolling[m] = Vector3(from.x, from.y, 0.0)
	_squad._held[m] = 1


func moved(m: int, at: Vector2) -> void:
	if _rolling.has(m):
		_rolling[m] = Vector3(at.x, at.y, _rolling[m].z)


func ended(m: int, at: Vector2) -> void:
	if _rolling.erase(m):
		_land(m, at)


func _land(m: int, at: Vector2) -> void:
	if _squad._is_out(m):
		return
	_squad._hold_position[m] = _squad._free_place(at, _squad._floats(m))
	_squad._world_positions[m] = _squad._hold_position[m]
	_squad._offsets[m] = _squad._hold_position[m] - _squad._tamer_pos
	_squad._held[m] = 1 if _squad._queued_count(m) > 0 else 0


func _stop(m: int) -> void:
	for k: int in _rolling.keys():
		if m == -1 or k == m:
			var at: Vector2 = place_of(k)
			_rolling.erase(k)
			_squad.roll_stopped.emit(k)
			_land(k, at)


# --- Il suo posto -------------------------------------------------------------

## Il mostro m esce dal punto at: con la passiva scava la sua conca.
func leaves(m: int, at: Vector2) -> void:
	_rolling.erase(m)
	_squad.roll_stopped.emit(m)
	if not _squad._inborn.has(m, Effect.OWN_HOLLOW) or _squad._is_down(m):
		return
	hollows = hollows.filter(func(hollow: Hollow) -> bool: return hollow.owner != m)
	var made: Hollow = Hollow.new()
	made.owner = m
	made.at = at
	made.radius = _squad._passives[m].radius
	hollows.append(made)


## È entrato in campo: ci torna rotolando, e travolge chi c'è in mezzo.
func entered(m: int, at: Vector2) -> void:
	for hollow: Hollow in hollows.duplicate():
		if hollow.owner != m:
			continue
		hollows.erase(hollow)
		if _squad._is_down(m) or at.distance_to(hollow.at) < 0.5:
			return
		var blow: AttackInfo = _squad._base_attack(m, _squad.monsters[m])
		blow.damage *= _squad._passives[m].bonus
		blow.scrapes = 1
		take_off(m, at)
		_squad.roll_home.emit(m, blow, at, hollow.at, HOME_WIDTH, HOME_SPEED)


# Chi sta in una conca prende metà del danno.
func _shelter() -> void:
	var inside: PackedInt32Array = PackedInt32Array()
	var tamer: bool = false
	for hollow: Hollow in hollows:
		tamer = tamer or hollow.at.distance_to(_squad._tamer_pos) <= hollow.radius
		for m: int in _squad.monsters.size():
			if m != hollow.owner and _squad._stands(m) and hollow.at.distance_to(_squad._world_positions[m]) <= hollow.radius and not inside.has(m):
				inside.append(m)
	if inside != _sheltered or tamer != _tamer_in:
		_sheltered = inside
		_tamer_in = tamer
		_squad.shelter_changed.emit(tamer, inside, SHELTER)


# --- Mano di lima -------------------------------------------------------------

## La mossa del mostro m sta per partire: quello che le dà chi ha lanciato subito prima.
func rides(m: int, rider: HordeRiders.Rider, first: bool) -> void:
	if not first and _last >= 0 and _last != m:
		var passive: PassiveData = _squad._inborn.with(_last, Effect.FILE_HAND)
		if passive != null:
			rider.scraper = _last
			rider.scrapes = passive.count
	_last = m


func note_for(m: int, move: TechniqueData, before: int) -> String:
	if move.effect == TechniqueData.Effect.ROLL and gauge_of(m) != null:
		return ""
	if before >= 0 and before != m and move.hurts() and _squad._inborn.with(before, Effect.FILE_HAND) != null:
		return "%s ci passa la lima: una scaglia a testa" % _squad.monsters[before].name_at(_squad._stage[before])
	return ""
