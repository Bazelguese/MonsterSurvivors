class_name HordeBalloon
extends RefCounted
## Hot Air (TechniqueData.Effect.BALLOON): il pesce palla sgonfiandosi schizza via, e rimbalza da un
## nemico all'altro. Le stesse regole servono al volo vero, alla mira e ai colpi legati. È un pezzo
## dell'orda: i segnali sono i suoi.

## Il volo non dura mai di più.
const LONGEST: float = 5.0
## Quanto è alto un rimbalzo.
const HOP_HEIGHT: float = 0.9
## Dalla parte del nemico: si ferma addosso, non nel suo centro.
const TOUCH: float = 0.5

class Flight:
	var source: int = -1
	var attack: AttackInfo
	var at: Vector2
	var from: Vector2
	## Dove va (la prima corsa) o chi va a prendere (uid; 0 = nessuno).
	var to: Vector2
	var prey: int = 0
	var speed: float = 20.0
	var left: int = 0
	var reach: float = 0.0
	var width: float = 0.0
	var time: float = 0.0
	## Chi ha già preso in questo giro, e l'ultimo.
	var touched: Dictionary[int, bool] = {}
	var last: int = 0

var _horde: Horde
var _flights: Array[Flight] = []


func _init(horde: Horde) -> void:
	_horde = horde


## Il primo nemico sulla strada da from a to larga width (-1 = nessuno).
func first_on_way(from: Vector2, to: Vector2, width: float) -> int:
	var length: float = from.distance_to(to)
	if length <= 0.0001:
		return -1
	var way: Vector2 = (to - from) / length
	var best: int = -1
	var nearest: float = INF
	for i: int in _horde._count:
		if _horde._hp[i] <= 0.0:
			continue
		var rel: Vector2 = _horde._pos[i] - from
		var along: float = rel.dot(way)
		if along < 0.0 or along > length + _horde._radius[i] or absf(rel.cross(way)) > width * 0.5 + _horde._radius[i] or along >= nearest:
			continue
		best = i
		nearest = along
	return best


## Il prossimo: il più vicino ad at entro reach che non è fra i presi, e mai last. Finiti quelli si
## ricomincia (touched si svuota). -1 = nessuno.
func next_from(at: Vector2, reach: float, touched: Dictionary[int, bool], last: int) -> int:
	var best: int = _nearest(at, reach, touched, last)
	if best < 0 and not touched.is_empty():
		touched.clear()
		best = _nearest(at, reach, touched, last)
	return best


func _nearest(at: Vector2, reach: float, touched: Dictionary[int, bool], last: int) -> int:
	var best: int = -1
	var nearest: float = INF
	for i: int in _horde._count:
		if _horde._hp[i] <= 0.0 or _horde._uid[i] == last or touched.has(_horde._uid[i]):
			continue
		var gap: float = _horde._pos[i].distance_to(at)
		if gap - _horde._radius[i] <= reach and gap < nearest:
			best = i
			nearest = gap
	return best


## Il volo di move da from verso to, coi nemici fermi dove sono: [chi, dopo quanti secondi, dove].
func path(move: TechniqueData, from: Vector2, to: Vector2) -> Array[Array]:
	var out: Array[Array] = []
	var first: int = first_on_way(from, to, move.width)
	var at: Vector2 = from
	var time: float = 0.0
	var speed: float = maxf(move.dash_speed, 0.1)
	if first < 0:
		at = to
		time = from.distance_to(to) / speed
		first = next_from(at, move.bounce_reach, {}, 0)
	var touched: Dictionary[int, bool] = {}
	var i: int = first
	for hop: int in move.bounces + 1:
		if i < 0 or time > LONGEST:
			break
		time += at.distance_to(_horde._pos[i]) / speed
		at = _horde._pos[i]
		touched[_horde._uid[i]] = true
		out.append([i, time, at])
		i = next_from(at, move.bounce_reach, touched, _horde._uid[i])
	return out


## Il mostro source parte.
func start(move: TechniqueData, attack: AttackInfo, source: int, from: Vector2, to: Vector2) -> void:
	stop(source)
	var flight: Flight = Flight.new()
	flight.source = source
	flight.attack = attack
	flight.attack.single_target = true
	flight.at = from
	flight.from = from
	flight.to = to
	flight.speed = maxf(move.dash_speed, 0.1)
	flight.left = move.bounces + 1
	flight.reach = move.bounce_reach
	flight.width = move.width
	var first: int = first_on_way(from, to, move.width)
	flight.prey = _horde._uid[first] if first >= 0 else 0
	_flights.append(flight)


## Il volo di source finisce prima (è andato a terra, o è uscito).
func stop(source: int) -> void:
	_flights = _flights.filter(func(flight: Flight) -> bool: return flight.source != source)


func advance(sim_delta: float) -> void:
	if sim_delta <= 0.0:
		return
	for flight: Flight in _flights.duplicate():
		flight.time += sim_delta
		var room: float = flight.speed * sim_delta
		# Più nemici attaccati si prendono anche nello stesso fotogramma.
		while room > 0.0 and flight.left > 0:
			var i: int = _horde._uid.find(flight.prey) if flight.prey != 0 else -1
			if flight.prey != 0 and (i < 0 or i >= _horde._count or _horde._hp[i] <= 0.0):
				# È caduto prima: ne cerca un altro da dov'è.
				_aim_next(flight)
				if flight.prey == 0:
					flight.left = 0
				continue
			var goal: Vector2 = _horde._pos[i] if i >= 0 else flight.to
			var gap: float = flight.at.distance_to(goal)
			if gap > room:
				flight.at = flight.at.move_toward(goal, room)
				break
			room -= gap
			flight.at = goal
			if i >= 0:
				_hit(flight, i)
			elif not _aim_next(flight):
				flight.left = 0
		if flight.time > LONGEST:
			flight.left = 0
		if flight.left <= 0:
			_flights.erase(flight)
			_horde.balloon_ended.emit(flight.source, flight.at)
			continue
		var goal: int = _horde._uid.find(flight.prey) if flight.prey != 0 else -1
		var end: Vector2 = _horde._pos[goal] if goal >= 0 and goal < _horde._count else flight.to
		var whole: float = flight.from.distance_to(end)
		var share: float = clampf(1.0 - flight.at.distance_to(end) / whole, 0.0, 1.0) if whole > 0.01 else 1.0
		_horde.balloon_moved.emit(flight.source, flight.at, sin(share * PI) * minf(HOP_HEIGHT, whole * 0.35))


func _aim_next(flight: Flight) -> bool:
	var i: int = next_from(flight.at, flight.reach, flight.touched, flight.last)
	flight.prey = _horde._uid[i] if i >= 0 else 0
	flight.from = flight.at
	return i >= 0


func _hit(flight: Flight, i: int) -> void:
	flight.touched[_horde._uid[i]] = true
	flight.last = _horde._uid[i]
	flight.left -= 1
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.1, flight.attack)
	_horde.balloon_bounced.emit(flight.at, flight.attack)
	if flight.left > 0 and not _aim_next(flight):
		flight.left = 0


func clear() -> void:
	_flights.clear()
