class_name ZonesRoads
extends Node
## Le strade libere (docs/PIANO_STRADA.md, sezione 6): fra due roccaforti liberate i sentieri
## diventano verdi, le pattuglie non ci passano, in sella lo slancio è pieno da subito e un
## gruppo di creature sane corre accanto per un tratto. Qui si decide quali sono e chi ci sta
## sopra; parla solo a segnali.

## I tratti liberi (da x, z a x, z).
signal roads_changed(roads: Array[Vector4])
## Il domatore è su una strada libera.
signal free_road_changed(active: bool)
## Per ZonesPack: creature di questa linea corrono accanto; lasciano la strada.
signal runners_wanted(monster: MonsterData)
signal runners_dismissed
signal told(what: String, more: String, color: Color)

@export var config: ZonesConfig

const COLOR: Color = Color(0.45, 0.92, 0.55)
## Un tratto si guarda ogni tante unità, per sapere se passa da terra nemica.
const PROBE: float = 4.0

var _freed: PackedByteArray = PackedByteArray()
var _roads: Array[Vector4] = []
var _tamer: Vector2 = Vector2.ZERO
var _on_road: bool = false
var _full: bool = false
var _busy: bool = false
var _met: bool = false
var _sim_speed: float = 1.0
# Le creature accanto: quanto manca prima che ne possano arrivare altre, quanto restano ancora.
var _rest: float = 0.0
var _beside: float = 0.0


func _process(delta: float) -> void:
	var sim_delta: float = delta * _sim_speed
	if sim_delta <= 0.0 or _roads.is_empty():
		return
	_rest = maxf(_rest - sim_delta, 0.0)
	if _beside > 0.0:
		_beside -= sim_delta
		if _beside <= 0.0 or not _full or not _on_road or _busy:
			_dismiss()
	elif _full and _on_road and _rest <= 0.0 and not _busy:
		_beside = config.runner_seconds
		runners_wanted.emit(_line_near())
		if not _met:
			_met = true
			told.emit("Strada libera", "Corrono con te", COLOR)


# --- Collegamenti -----------------------------------------------------------------------

func on_run_drawn(drawn: ZonesConfig) -> void:
	config = drawn
	_freed.resize(config.strongholds.size())
	_freed.fill(0)
	_met = false
	_renew()


func on_stronghold_freed(index: int) -> void:
	_freed[index] = 1
	_renew()


func on_stronghold_retaken(index: int, _size: int) -> void:
	_freed[index] = 0
	_renew()


func on_tamer_position_changed(at: Vector3) -> void:
	_tamer = Vector2(at.x, at.z)
	_look_down()


func on_momentum_changed(share: float) -> void:
	_full = share >= config.full_momentum


## Da ZonesEvents: durante un evento le creature non vengono (una cosa per viaggio).
func on_event_changed(active: bool) -> void:
	_busy = active


func on_sim_speed_changed(sim_speed: float) -> void:
	_sim_speed = sim_speed


func on_arena_entered(_index: int) -> void:
	_roads.clear()
	_look_down()
	if _beside > 0.0:
		_dismiss()


## Le strade libere adesso (per le prove).
func roads() -> Array[Vector4]:
	return _roads


# --- Quali sono ---------------------------------------------------------------------------

func _renew() -> void:
	_roads = routes(config, _freed)
	roads_changed.emit(_roads)
	_look_down()


func _look_down() -> void:
	var now: bool = _roads.any(func(road: Vector4) -> bool: return far_from(_tamer, road) <= config.road_half)
	if now != _on_road:
		_on_road = now
		free_road_changed.emit(now)


func _dismiss() -> void:
	_beside = 0.0
	_rest = config.runner_rest
	runners_dismissed.emit()


# La linea della roccaforte libera più vicina: sono le creature di quel posto, guarite.
func _line_near() -> MonsterData:
	var best: int = -1
	for k: int in _freed.size():
		if _freed[k] == 1 and (best < 0 or _tamer.distance_to(config.strongholds[k].center) < _tamer.distance_to(config.strongholds[best].center)):
			best = k
	return config.strongholds[best].guardian.monster


## Quanto è lontano un punto da un tratto.
static func far_from(at: Vector2, road: Vector4) -> float:
	return at.distance_to(Geometry2D.get_closest_point_to_segment(at, Vector2(road.x, road.y), Vector2(road.z, road.w)))


## I tratti che uniscono fra loro le roccaforti libere: per ogni coppia la strada più corta lungo
## i sentieri, senza passare da una roccaforte nemica né da una tana.
static func routes(config: ZonesConfig, freed: PackedByteArray) -> Array[Vector4]:
	var open: Array[Vector4] = []
	for road: Vector4 in config.paths:
		if _is_safe(config, freed, road):
			open.append(road)
	var found: Array[Vector4] = []
	for a: int in freed.size():
		for b: int in range(a + 1, freed.size()):
			if freed[a] == 1 and freed[b] == 1:
				for road: Vector4 in _shortest(open, config.strongholds[a].center, config.strongholds[b].center):
					if not found.has(road):
						found.append(road)
	return found


static func _is_safe(config: ZonesConfig, freed: PackedByteArray, road: Vector4) -> bool:
	var a: Vector2 = Vector2(road.x, road.y)
	var b: Vector2 = Vector2(road.z, road.w)
	for lair: Vector2 in config.lairs:
		if lair.distance_to(a) < 1.0 or lair.distance_to(b) < 1.0:
			return false
	for n: int in ceili(a.distance_to(b) / PROBE) + 1:
		var at: Vector2 = a.move_toward(b, n * PROBE)
		for k: int in freed.size():
			if freed[k] == 0 and config.strongholds[k].depth(at) < 0.0:
				return false
	return true


# Dijkstra sui sentieri: pochi tratti, si rifà solo quando una roccaforte cambia mano.
static func _shortest(open: Array[Vector4], from: Vector2, to: Vector2) -> Array[Vector4]:
	var far: Dictionary[Vector2, float] = {from.round(): 0.0}
	var came: Dictionary[Vector2, Vector4] = {}
	var waiting: Array[Vector2] = [from.round()]
	while not waiting.is_empty():
		waiting.sort_custom(func(p: Vector2, q: Vector2) -> bool: return far[p] < far[q])
		var here: Vector2 = waiting.pop_front()
		if here == to.round():
			break
		for road: Vector4 in open:
			var a: Vector2 = Vector2(road.x, road.y).round()
			var b: Vector2 = Vector2(road.z, road.w).round()
			if here != a and here != b:
				continue
			var next: Vector2 = b if here == a else a
			var total: float = far[here] + a.distance_to(b)
			if total < far.get(next, INF):
				far[next] = total
				came[next] = road
				if not waiting.has(next):
					waiting.append(next)
	var found: Array[Vector4] = []
	var at: Vector2 = to.round()
	while came.has(at):
		var road: Vector4 = came[at]
		found.append(road)
		var a: Vector2 = Vector2(road.x, road.y).round()
		at = Vector2(road.z, road.w).round() if at == a else a
	return found
