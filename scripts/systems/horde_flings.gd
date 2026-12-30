class_name HordeFlings
extends RefCounted
## Empty Nest del cuculo: gli ingannati volano via a ventaglio, e ognuno ferisce chi incontra. Il primo
## che prende va a terra. È un pezzo dell'orda: i segnali sono i suoi.

const SPEED: float = 13.0
const HEIGHT: float = 1.1
const SHORTEST: float = 0.3
## Quanto è largo chi vola, oltre al suo corpo.
const REACH: float = 0.35
## Fin dove si cercano i vicini di chi vola: il corpo più largo di un nemico.
const LARGEST: float = 2.5

class Flight:
	var uid: int = 0
	var from: Vector2
	var to: Vector2
	var time: float = 0.0
	var total: float = 1.0
	var blow: AttackInfo
	var hit: Dictionary[int, bool] = {}

var _horde: Horde
var _flights: Array[Flight] = []


func _init(horde: Horde) -> void:
	_horde = horde


## Il mostro source, che è in at, butta fuori i suoi ingannati verso to, larghi angle gradi in tutto.
func start(technique: TechniqueData, attack: AttackInfo, source: int, at: Vector2, to: Vector2, angle: float) -> void:
	var way: Vector2 = at.direction_to(to)
	if way == Vector2.ZERO:
		way = Vector2.DOWN
	var blow: AttackInfo = attack.with_damage(attack.damage)
	blow.can_knock_down = true
	blow.knockback = 0.0
	var thrown: PackedInt32Array = PackedInt32Array()
	for i: int in _horde._wiles.fooled_by(source):
		if _horde._elite_id[i] >= 0:
			_horde._wiles.release(i)
			_horde._thorn_strike(i, attack.with_damage(attack.damage * technique.fling_elite))
		elif not _horde._is_airborne(i):
			thrown.append(i)
	# Ognuno dalla sua parte del ventaglio: chi è a sinistra vola a sinistra.
	var order: Array[int] = []
	order.assign(Array(thrown))
	order.sort_custom(func(x: int, y: int) -> bool: return way.cross(_horde._pos[x] - at) < way.cross(_horde._pos[y] - at))
	var reach: float = at.distance_to(to)
	for k: int in order.size():
		var i: int = order[k]
		var turn: float = deg_to_rad(angle) * ((k + 0.5) / order.size() - 0.5)
		_horde._wiles.release(i)
		_horde._thorn_strike(i, blow)
		if _horde._hp[i] <= 0.0:
			continue
		var flight: Flight = Flight.new()
		flight.uid = _horde._uid[i]
		flight.from = _horde._pos[i]
		flight.to = _horde._kept_free(at + way.rotated(turn) * reach, _horde._radius[i], _horde._floats(i))
		flight.total = maxf(flight.from.distance_to(flight.to) / SPEED, SHORTEST)
		flight.blow = blow
		_flights.append(flight)
		_horde._knock[i] = Vector2.ZERO
		_horde._lift_left[i] = flight.total - 0.001
		_horde._lift_total[i] = flight.total
		_horde._lift_height[i] = HEIGHT
		_horde._lift_rise[i] = flight.total * 0.5
		_horde._lift_source[i] = source
		_horde._m33a_on = true
		_horde.enemy_hurled.emit(flight.from, flight.to, flight.total)


func advance(sim_delta: float) -> void:
	for k: int in range(_flights.size() - 1, -1, -1):
		var flight: Flight = _flights[k]
		var i: int = _horde._uid.find(flight.uid)
		if i < 0 or i >= _horde._count or _horde._hp[i] <= 0.0:
			_flights.remove_at(k)
			continue
		flight.time = minf(flight.time + sim_delta, flight.total)
		_horde._pos[i] = flight.from.lerp(flight.to, flight.time / flight.total)
		_horde._knock[i] = Vector2.ZERO
		_horde._vel[i] = Vector2.ZERO
		_bump(i, flight)
		if flight.time >= flight.total:
			_flights.remove_at(k)


# Chi vola ferisce chi incontra, ognuno una volta; il primo va a terra.
func _bump(i: int, flight: Flight) -> void:
	for j: int in _horde._mixed.around(_horde._pos[i], _horde._radius[i] + REACH + LARGEST):
		if j == i or _horde._hp[j] <= 0.0 or flight.hit.has(_horde._uid[j]) or _horde._is_airborne(j) \
				or _horde._pos[i].distance_to(_horde._pos[j]) > _horde._radius[i] + _horde._radius[j] + REACH:
			continue
		var first: bool = flight.hit.is_empty()
		flight.hit[_horde._uid[j]] = true
		_horde._thorn_strike(j, flight.blow)
		if first and _horde._hp[j] > 0.0:
			_horde._set_hitter(flight.blow.source, flight.blow.technique)
			_horde._topple(j)


## Quanti stanno volando (per le prove).
func flying() -> int:
	return _flights.size()
