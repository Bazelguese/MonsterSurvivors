class_name ZonesRoute
extends RefCounted
## La strada da un punto a un altro della brughiera (docs/superpowers/specs/2026-12-27-mappa-libro-design.md,
## passo L3): segue i sentieri come sono disegnati, taglia nell'erba se allunga troppo e gira al largo
## dalle roccaforti nemiche. Solo conti: la usano il filo sulla mappa e la freccia in partita.

const CONFIG: ZonesMapConfig = preload("res://data/config/zones_map.tres")

## Quanta strada in più vale attraversare una parete, e ogni quanto si guarda se ce n'è una.
const WALL_TOLL: float = 5000.0
const WALL_STEP: float = 8.0


## Il punto di un sentiero più vicino a dove si è: quanto dista, e quanta strada c'è da lì ai due capi.
class Foot:
	var off: float = INF
	## Quanto costa arrivarci da fuori.
	var cost: float = INF
	var at: Vector2 = Vector2.ZERO
	## Il tratto di sentiero in cui cade.
	var piece: int = 0
	var before: float = 0.0
	var after: float = 0.0


## Punto per punto, dal primo all'ultimo compresi. freed: una casella per roccaforte.
static func find(config: ZonesConfig, freed: PackedByteArray, from: Vector2, to: Vector2) -> PackedVector2Array:
	var book: ZonesMapBookData = config.map_book
	var off_road: float = book.off_road
	var roads: Array[PackedVector2Array] = _open_roads(config)
	var starts: Array[Foot] = []
	var ends: Array[Foot] = []
	# Dritti, se in mezzo non c'è una parete.
	var best: float = from.distance_to(to) * off_road + _wall_toll(book, from, to)
	var found: PackedVector2Array = PackedVector2Array([from, to])
	# Tutte e due sullo stesso sentiero.
	for k: int in roads.size():
		starts.append(_foot(book, roads[k], from))
		ends.append(_foot(book, roads[k], to))
		var total: float = starts[k].cost + ends[k].cost + absf(starts[k].before - ends[k].before)
		if total < best:
			best = total
			found = _whole(from, [_part(roads[k], starts[k], ends[k])], to)
	# Se no, di incrocio in incrocio (Dijkstra: sono una ventina di sentieri).
	var far: Dictionary[Vector2, float] = {}
	var came: Dictionary[Vector2, PackedVector2Array] = {}
	var back: Dictionary[Vector2, Vector2] = {}
	for k: int in roads.size():
		for side: int in 2:
			var near: Vector2 = _end_of(roads[k], side)
			var total: float = starts[k].cost + (starts[k].before if side == 0 else starts[k].after)
			if total < far.get(near, INF):
				far[near] = total
				came[near] = _tail(roads[k], starts[k], side)
				back.erase(near)
	var done: Dictionary[Vector2, bool] = {}
	while true:
		var here: Vector2 = Vector2.INF
		for spot: Vector2 in far:
			if not done.has(spot) and far[spot] < far.get(here, INF):
				here = spot
		if here == Vector2.INF or far[here] >= best:
			break
		done[here] = true
		var passed: float = far[here] + _toll(config, freed, here, from, to)
		for k: int in roads.size():
			for side: int in 2:
				if _end_of(roads[k], side) != here:
					continue
				var total: float = passed + (ends[k].before if side == 0 else ends[k].after) + ends[k].cost
				if total < best:
					best = total
					var last: PackedVector2Array = _tail(roads[k], ends[k], side)
					last.reverse()
					var lines: Array[PackedVector2Array] = _walked(here, came, back)
					lines.append(last)
					found = _whole(from, lines, to)
				var next: Vector2 = _end_of(roads[k], 1 - side)
				if passed + starts[k].before + starts[k].after < far.get(next, INF):
					far[next] = passed + starts[k].before + starts[k].after
					came[next] = roads[k].duplicate()
					if side == 1:
						came[next].reverse()
					back[next] = here
	return found


static func length(route: PackedVector2Array) -> float:
	var total: float = 0.0
	for k: int in route.size() - 1:
		total += route[k].distance_to(route[k + 1])
	return total


## Il punto della strada così avanti (l'ultimo, se è più corta).
static func ahead(route: PackedVector2Array, distance: float) -> Vector2:
	for k: int in route.size() - 1:
		var step: float = route[k].distance_to(route[k + 1])
		if step >= distance and step > 0.0:
			return route[k].lerp(route[k + 1], distance / step)
		distance -= step
	return route[-1]


# I sentieri di questa partita: quelli delle altre due tane non portano a niente.
static func _open_roads(config: ZonesConfig) -> Array[PackedVector2Array]:
	var roads: Array[PackedVector2Array] = []
	var book: ZonesMapBookData = config.map_book
	for k: int in book.roads.size():
		if book.spurs[k] < 0 or config.lairs[book.spurs[k]].distance_to(config.lair) < 1.0:
			roads.append(book.roads[k])
	return roads


# Un incrocio è un capo di sentiero, arrotondato perché quelli di sentieri diversi coincidano.
static func _end_of(road: PackedVector2Array, side: int) -> Vector2:
	return (road[0] if side == 0 else road[-1]).round()


static func _foot(book: ZonesMapBookData, road: PackedVector2Array, spot: Vector2) -> Foot:
	var foot: Foot = _nearest_foot(book, road, spot, false)
	if _wall_toll(book, spot, foot.at) > 0.0:
		# In mezzo c'è una parete: meglio un punto più lontano, ma che si raggiunge.
		var open: Foot = _nearest_foot(book, road, spot, true)
		if open.off < INF:
			foot = open
	foot.cost = foot.off * book.off_road + _wall_toll(book, spot, foot.at)
	return foot


static func _nearest_foot(book: ZonesMapBookData, road: PackedVector2Array, spot: Vector2, only_open: bool) -> Foot:
	var foot: Foot = Foot.new()
	var walked: float = 0.0
	for k: int in road.size() - 1:
		var at: Vector2 = Geometry2D.get_closest_point_to_segment(spot, road[k], road[k + 1])
		if spot.distance_to(at) < foot.off and (not only_open or _wall_toll(book, spot, at) == 0.0):
			foot.off = spot.distance_to(at)
			foot.at = at
			foot.piece = k
			foot.before = walked + road[k].distance_to(at)
		walked += road[k].distance_to(road[k + 1])
	foot.after = walked - foot.before
	return foot


# Da un punto del sentiero a uno dei suoi capi.
static func _tail(road: PackedVector2Array, foot: Foot, side: int) -> PackedVector2Array:
	var line: PackedVector2Array = PackedVector2Array([foot.at])
	if side == 0:
		for k: int in range(foot.piece, -1, -1):
			line.append(road[k])
	else:
		line.append_array(road.slice(foot.piece + 1))
	return line


static func _part(road: PackedVector2Array, a: Foot, b: Foot) -> PackedVector2Array:
	if a.before > b.before:
		var turned: PackedVector2Array = _part(road, b, a)
		turned.reverse()
		return turned
	var line: PackedVector2Array = PackedVector2Array([a.at])
	line.append_array(road.slice(a.piece + 1, b.piece + 1))
	line.append(b.at)
	return line


static func _walked(here: Vector2, came: Dictionary[Vector2, PackedVector2Array], back: Dictionary[Vector2, Vector2]) -> Array[PackedVector2Array]:
	var lines: Array[PackedVector2Array] = [came[here]]
	while back.has(here):
		here = back[here]
		lines.push_front(came[here])
	return lines


static func _whole(from: Vector2, lines: Array[PackedVector2Array], to: Vector2) -> PackedVector2Array:
	var whole: PackedVector2Array = PackedVector2Array([from])
	for line: PackedVector2Array in lines + [PackedVector2Array([to])]:
		for spot: Vector2 in line:
			if whole[-1].distance_to(spot) > 0.05:
				whole.append(spot)
	if whole.size() == 1:
		whole.append(to)
	return whole


# Fuori dai sentieri, attraverso dove non si può andare: solo se non c'è altro.
static func _wall_toll(book: ZonesMapBookData, a: Vector2, b: Vector2) -> float:
	if book.shape == null:
		return 0.0
	var steps: int = ceili(a.distance_to(b) / WALL_STEP)
	for k: int in range(1, steps):
		if book.shape.is_outside(a.lerp(b, k / float(steps))):
			return WALL_TOLL
	return 0.0


# Passare in mezzo a una roccaforte nemica pesa come tanta strada in più, se non è da lì che si parte o lì che si va.
static func _toll(config: ZonesConfig, freed: PackedByteArray, at: Vector2, from: Vector2, to: Vector2) -> float:
	for k: int in config.strongholds.size():
		var place: StrongholdData = config.strongholds[k]
		if freed[k] == 0 and place.depth(at) < 0.0 and place.depth(from) > 0.0 and place.depth(to) > 0.0:
			return CONFIG.enemy_toll
	return 0.0
