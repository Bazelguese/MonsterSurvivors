class_name HordeKids
extends RefCounted
## I figli del cactus nell'orda (GaugeData.Fill.CHILDREN): a chi stanno addosso, quando tornano a casa e chi
## pungono per strada. Con loro Family Ties (TechniqueData.Effect.CALL_HOME), che trascina i nemici, Chip off the
## Old Block, che li fa scoppiare di spine, e Mette radici. È un pezzo dell'orda: i segnali sono i suoi.

enum State { FLYING, HOLDING, ROLLING, DRAGGING, ROOTED }
const FLIGHT: float = 0.35
const LIFT: float = 1.4
const ROLL_SPEED: float = 9.0
const DRAG_SPEED: float = 14.0
const BODY: float = 0.35
## Chi sta a tanto dalla strada viene trascinato anche lui, e quanto lontano dal cactus finisce il mucchio.
const HAUL_REACH: float = 0.9
const HEAP_AT: float = 1.9
const HEAP_ROOM: float = 0.45
const STING_EVERY: float = 1.0
## Le spine di chi ha messo radici ne prendono pochi per volta.
const ROOT_STRUCK: int = 3
## Da quanti insieme è un bel mucchio.
const BIG: int = 5
## Un élite non si sposta: resta rallentato per tanto.
const ELITE_SLOW: float = 0.4
const ELITE_SLOW_SECONDS: float = 3.0

class Home:
	var at: Vector2
	## Quanti ne ha ancora sulla coda.
	var tail: int = 0
	var gauge: GaugeData
	var damage: float = 0.0
	var element: TypeData
	var affinity: float = 1.0

class Haul:
	var kids: int = 0
	var source: int = -1
	## Chi è già arrivato, anche se lo tiravano in due.
	var taken: Dictionary[int, bool] = {}

class Kid:
	var owner: int = -1
	var state: State = State.FLYING
	var prey: int = 0
	var from: Vector2
	var at: Vector2
	var lift: float = 0.0
	var turned: float = 0.0
	var time: float = 0.0
	var left: float = 0.0
	var sting_in: float = STING_EVERY
	var blow: AttackInfo
	## Chi ha già punto rotolando, chi sta trascinando, dove, col colpo di chi li indebolisce.
	var stung: Dictionary[int, bool] = {}
	var dragged: Array[int] = []
	var goal: Vector2
	var pull: AttackInfo
	var haul: Haul

var _horde: Horde
var kids: Array[Kid] = []
var homes: Dictionary[int, Home] = {}
var rooters: Dictionary[int, PassiveData] = {}
var _told: Dictionary[int, int] = {}
var _seen: bool = false


func _init(horde: Horde) -> void:
	_horde = horde


## Il cactus m è in at, con tail figli ancora sulla coda.
func placed(m: int, home: Home) -> void:
	homes[m] = home


func forget(m: int) -> void:
	homes.erase(m)
	_told.erase(m)
	kids = kids.filter(func(kid: Kid) -> bool: return kid.owner != m)


func out_of(m: int) -> int:
	return kids.filter(func(kid: Kid) -> bool: return kid.owner == m).size()


# --- A chi va -----------------------------------------------------------------

# Il più grosso entro reach da at che non ha ancora un figlio addosso (-1 = nessuno). taken: chi è già di un altro figlio.
func _biggest_free(at: Vector2, reach: float, taken: Array[int] = []) -> int:
	var busy: Dictionary[int, bool] = {}
	for i: int in taken:
		busy[_horde._uid[i]] = true
	for kid: Kid in kids:
		busy[kid.prey] = true
	var best: int = -1
	for i: int in _horde._mixed.around(at, reach):
		if _horde._hp[i] <= 0.0 or busy.has(_horde._uid[i]) or _horde._is_airborne(i):
			continue
		if best < 0 or _horde._chase._size_of(i) > _horde._chase._size_of(best) or _horde._chase._size_of(i) == _horde._chase._size_of(best) and _horde._pos[i].distance_squared_to(at) < _horde._pos[best].distance_squared_to(at):
			best = i
	return best


## Va' da papà: un figlio parte da from verso il più grosso entro reach.
func throw(m: int, from: Vector2, reach: float, blow: AttackInfo) -> void:
	var i: int = _biggest_free(from, reach)
	if i < 0 or not homes.has(m):
		return
	_new_kid(m, from, i, blow)
	_horde.kid_thrown.emit(m, _horde._pos[i])


func _new_kid(m: int, from: Vector2, i: int, blow: AttackInfo) -> Kid:
	var kid: Kid = Kid.new()
	kid.owner = m
	kid.from = from
	kid.at = from
	kid.prey = _horde._uid[i]
	kid.left = homes[m].gauge.hold_seconds
	kid.blow = blow
	kid.goal = _horde._pos[i]
	kids.append(kid)
	homes[m].tail = maxi(homes[m].tail - 1, 0)
	return kid


func _index_of(uid: int) -> int:
	var i: int = _horde._uid.find(uid) if uid != 0 else -1
	return i if i >= 0 and i < _horde._count and _horde._hp[i] > 0.0 else -1


# --- Family Ties --------------------------------------------------------------

## Tutti a casa: chi è sulla coda va prima sul gruppo in aimed, largo size; poi ognuno torna col suo nemico.
func call_home(m: int, attack: AttackInfo, aimed: Vector2, size: float) -> void:
	if not homes.has(m):
		return
	var home: Home = homes[m]
	for k: int in home.tail:
		var i: int = _biggest_free(aimed, size)
		if i < 0:
			break
		var kid: Kid = _new_kid(m, home.at, i, null)
		kid.at = _horde._pos[i]
		kid.state = State.HOLDING
		_horde._notes.count(&"CHILDREN_STUCK", m)
	var heap: Vector2 = home.at + (home.at.direction_to(aimed) if home.at.distance_to(aimed) > 0.1 else Vector2.DOWN) * HEAP_AT
	var haul: Haul = Haul.new()
	haul.source = m
	for kid: Kid in kids:
		if kid.owner != m:
			continue
		if kid.state == State.ROOTED or kid.state == State.FLYING and _index_of(kid.prey) < 0:
			_roll_home(kid)
			continue
		if kid.state == State.ROLLING:
			continue
		var i: int = _index_of(kid.prey)
		if i >= 0 and _horde._elite_id[i] >= 0:
			_horde._set_hitter(m, attack.technique)
			_horde._apply_statuses(i, ELITE_SLOW, ELITE_SLOW_SECONDS, 0.0, true)
			_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.01, _single(attack))
			_roll_home(kid)
			continue
		kid.state = State.DRAGGING
		kid.lift = 0.0
		kid.goal = _horde._kept_free(heap, BODY, false)
		kid.pull = attack
		kid.haul = haul
		kid.dragged = [] as Array[int]
		if i >= 0:
			kid.at = _horde._pos[i]
			kid.dragged.append(kid.prey)
		haul.kids += 1


## Chi prenderebbe Family Ties di m, e quando: [chi, fra quanto, dove], dal primo. Un élite subito, gli altri quando il
## figlio che li porta arriva al mucchio.
func path(m: int, aimed: Vector2, size: float) -> Array[Array]:
	var out: Array[Array] = []
	if not homes.has(m):
		return out
	var home: Home = homes[m]
	var preys: Array[int] = []
	var starts: PackedVector2Array = PackedVector2Array()
	for kid: Kid in kids:
		if kid.owner == m and kid.state in [State.HOLDING, State.FLYING, State.DRAGGING] and _index_of(kid.prey) >= 0:
			preys.append(_index_of(kid.prey))
			starts.append(_horde._pos[preys[-1]])
	for k: int in home.tail:
		var i: int = _biggest_free(aimed, size, preys)
		if i < 0:
			break
		preys.append(i)
		starts.append(_horde._pos[i])
	var heap: Vector2 = _horde._kept_free(home.at + (home.at.direction_to(aimed) if home.at.distance_to(aimed) > 0.1 else Vector2.DOWN) * HEAP_AT, BODY, false)
	var taken: Dictionary[int, bool] = {}
	for k: int in preys.size():
		var i: int = preys[k]
		if _horde._elite_id[i] >= 0:
			if not taken.has(i):
				taken[i] = true
				out.append([i, 0.0, _horde._pos[i]])
			continue
		var road: float = starts[k].distance_to(heap)
		for other: int in PackedInt32Array([i]) + _horde._mixed.around((starts[k] + heap) * 0.5, road * 0.5 + HAUL_REACH):
			if taken.has(other):
				continue
			if other != i:
				var near: Vector2 = Geometry2D.get_closest_point_to_segment(_horde._pos[other], starts[k], heap)
				if _horde._elite_id[other] >= 0 or _horde._pin_left[other] > 0.0 or _horde._is_airborne(other) or near.distance_to(_horde._pos[other]) > HAUL_REACH + _horde._radius[other]:
					continue
			taken[other] = true
			out.append([other, road / DRAG_SPEED, heap])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return out


static func _single(attack: AttackInfo) -> AttackInfo:
	attack.single_target = true
	return attack


func _drag(kid: Kid, sim_delta: float) -> void:
	var before: Vector2 = kid.at
	kid.at = kid.at.move_toward(kid.goal, DRAG_SPEED * sim_delta)
	kid.turned += DRAG_SPEED * sim_delta / BODY
	for i: int in _horde._mixed.around(kid.at, HAUL_REACH):
		if _horde._elite_id[i] < 0 and _horde._pin_left[i] <= 0.0 and not _horde._is_airborne(i) and not kid.dragged.has(_horde._uid[i]):
			kid.dragged.append(_horde._uid[i])
	var step: Vector2 = kid.at - before
	for uid: int in kid.dragged:
		var i: int = _index_of(uid)
		if i < 0 or _horde._pin_left[i] > 0.0:
			continue
		var gap: float = _horde._pos[i].distance_to(kid.goal)
		if gap > HEAP_ROOM:
			var to: Vector2 = _horde._pos[i] + step if step.length() > 0.0001 and _horde._pos[i].distance_to(kid.at) < HAUL_REACH * 2.0 else _horde._pos[i].move_toward(kid.goal, DRAG_SPEED * sim_delta)
			_horde._pos[i] = _horde._kept_free(to, _horde._radius[i], _horde._floats(i))
			_horde._knock[i] = Vector2.ZERO
			if _horde._locks != null:
				_horde._locks.moved(i, kid.pull.technique, _horde._status[i])
			if not _horde._quills.skewerers.is_empty():
				_horde._quills.pushed(i)
	if kid.at.distance_to(kid.goal) > 0.05:
		return
	var fresh: int = 0
	for uid: int in kid.dragged:
		if kid.haul.taken.has(uid):
			continue
		kid.haul.taken[uid] = true
		fresh += 1
		var i: int = _index_of(uid)
		if i >= 0:
			_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.01, _single(kid.pull))
	kid.haul.kids -= 1
	_horde._notes.count(&"DRAGGED_HOME", kid.owner, fresh)
	if kid.haul.kids == 0 and kid.haul.taken.size() >= BIG:
		_horde._notes.count(&"BIG_HAUL", kid.owner)
	kid.dragged = [] as Array[int]
	_roll_home(kid)


# --- Chip off the Old Block ---------------------------------------------------

## Dove scoppiano: ogni figlio di m, dovunque sia, e il cactus in home.
func spots_of(m: int, home: Vector2) -> PackedVector2Array:
	var out: PackedVector2Array = [home]
	for kid: Kid in kids:
		if kid.owner == m or m < 0:
			out.append(kid.at)
	return out


## Tutti scoppiano di spine; chi è preso di nuovo prende meno. Poi tornano a casa.
func burst(attack: AttackInfo, home: Vector2) -> PackedVector2Array:
	var move: TechniqueData = attack.technique
	var spots: PackedVector2Array = spots_of(attack.source, home)
	var again: AttackInfo = attack.with_damage(attack.damage * move.again_share)
	again.can_react = false
	again.technique = move
	again.single_target = true
	attack.single_target = true
	var struck: Dictionary[int, bool] = {}
	for spot: Vector2 in spots:
		var near: PackedInt32Array = PackedInt32Array()
		for i: int in _horde._mixed.around(spot, move.hit_radius):
			near.append(_horde._uid[i])
		for uid: int in near:
			var i: int = _index_of(uid)
			if i >= 0:
				_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.01, again if struck.has(uid) else attack)
				struck[uid] = true
	for kid: Kid in kids:
		if kid.owner == attack.source and kid.state != State.ROLLING:
			_roll_home(kid)
	return spots


# --- Il tempo -----------------------------------------------------------------

func _roll_home(kid: Kid) -> void:
	kid.state = State.ROLLING
	kid.prey = 0
	kid.lift = 0.0
	kid.stung.clear()


func _soft_blow(kid: Kid, share: float) -> AttackInfo:
	var home: Home = homes[kid.owner]
	var blow: AttackInfo = AttackInfo.new(home.damage * share, home.element, false)
	blow.source = kid.owner
	blow.affinity = home.affinity
	blow.leaves_mark = false
	return blow


func advance(sim_delta: float) -> void:
	if kids.is_empty() and homes.is_empty() and not _seen:
		return
	if sim_delta > 0.0:
		for kid: Kid in kids.duplicate():
			if not homes.has(kid.owner):
				kids.erase(kid)
				continue
			_live(kid, sim_delta)
	_tell()


func _live(kid: Kid, sim_delta: float) -> void:
	var gauge: GaugeData = homes[kid.owner].gauge
	var i: int = _index_of(kid.prey)
	match kid.state:
		State.FLYING:
			kid.time += sim_delta
			kid.goal = _horde._pos[i] if i >= 0 else kid.goal
			var done: float = minf(kid.time / FLIGHT, 1.0)
			kid.at = kid.from.lerp(kid.goal, done)
			kid.lift = sin(PI * done) * LIFT
			kid.turned += sim_delta * 14.0
			if done >= 1.0:
				_grab(kid, i)
		State.HOLDING:
			if i < 0:
				_bearer_fell(kid)
				return
			kid.at = _horde._pos[i]
			kid.lift = _horde._kind_draw_half[_horde._type[i]] * 1.1
			kid.left -= sim_delta
			if _horde._elite_id[i] < 0:
				_horde._set_hitter(kid.owner, null)
				_horde._apply_statuses(i, gauge.weight_slow, 0.25, 0.0)
			kid.sting_in -= sim_delta
			if kid.sting_in <= 0.0:
				kid.sting_in += STING_EVERY
				_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, kid.at, kid.at, gauge.radius, _soft_blow(kid, gauge.weight_damage))
			if kid.left <= 0.0:
				_roll_home(kid)
		State.ROOTED:
			kid.left -= sim_delta
			kid.sting_in -= sim_delta
			var passive: PassiveData = rooters.get(kid.owner)
			if kid.left <= 0.0 or passive == null:
				_roll_home(kid)
			elif kid.sting_in <= 0.0:
				kid.sting_in += passive.interval
				var spines: AttackInfo = _soft_blow(kid, passive.bonus)
				spines.most_struck = ROOT_STRUCK
				if _horde._single_target(kid.at, passive.radius) >= 0:
					_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, kid.at, kid.at, passive.radius, spines)
					_horde.kid_spiked.emit(kid.at)
		State.DRAGGING:
			_drag(kid, sim_delta)
		State.ROLLING:
			var home: Vector2 = homes[kid.owner].at
			kid.at = kid.at.move_toward(home, ROLL_SPEED * sim_delta)
			kid.turned += ROLL_SPEED * sim_delta / BODY
			for j: int in _horde._mixed.around(kid.at, BODY):
				if not kid.stung.has(_horde._uid[j]):
					kid.stung[_horde._uid[j]] = true
					var prick: AttackInfo = _soft_blow(kid, gauge.weight_damage)
					prick.single_target = true
					_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[j], _horde._pos[j], 0.01, prick)
			if kid.at.distance_to(home) < 0.5:
				kids.erase(kid)


# È arrivato sul nemico i (-1 = non c'è più).
func _grab(kid: Kid, i: int) -> void:
	if i < 0:
		_roll_home(kid)
		return
	kid.state = State.HOLDING
	var uid: int = kid.prey
	kid.blow.single_target = true
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.01, kid.blow)
	_horde._notes.count(&"CHILDREN_STUCK", kid.owner)
	if _index_of(uid) < 0:
		_bearer_fell(kid)


func _bearer_fell(kid: Kid) -> void:
	if not rooters.has(kid.owner):
		_roll_home(kid)
		return
	kid.state = State.ROOTED
	kid.at = _horde._kept_free(kid.at, BODY, false)
	kid.prey = 0
	kid.lift = 0.0
	kid.left = rooters[kid.owner].seconds
	kid.sting_in = 0.4


## Quanti hanno messo radici: sono cose sul campo.
func rooted() -> int:
	return kids.filter(func(kid: Kid) -> bool: return kid.state == State.ROOTED).size()


func _tell() -> void:
	for m: int in homes:
		var out: int = out_of(m)
		if _told.get(m, -1) != out:
			_told[m] = out
			_horde.kids_counted.emit(m, out)
	if _seen or not kids.is_empty():
		_horde.kids_told.emit(kids)
	_seen = not kids.is_empty()


func clear() -> void:
	kids.clear()
	_seen = true
