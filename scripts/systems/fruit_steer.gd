class_name FruitSteer
extends RefCounted
## Le strade dei frutti che si decidono volando: chi insegue piega verso i nemici, chi rimbalza sceglie
## il prossimo, chi sparisce dove riapparire, chi fa la guardia quando scattare. È un pezzo di
## FruitShots; la geometria resta in ShotRoad.

## Un angolo dopo l'altro così diversi che i colpi in guardia non si sovrappongono.
const GOLDEN: float = 2.39996
## Quante volte si tira a caso prima di prendere quello che c'è.
const TRIES: int = 6
const SLICES: int = 8  # e quanti spicchi guarda, se a caso trova sempre lo stesso
## In quante direzioni si tasta la roccia per capire da che parte è libera, e quanto lontano.
const FEELERS: int = 12
const FEEL: float = 0.6

var _shots: FruitShots
## Il domatore, e il bordo dello schermo a terra.
var tamer: Vector2 = Vector2.ZERO
var view: PackedVector2Array = PackedVector2Array()
var _turn_of: int = 0
var _dart_left: float = 0.0
## Quanti sono in guardia, per mostro, in questo fotogramma.
var _guards: Dictionary[int, int] = {}


func _init(shots: FruitShots) -> void:
	_shots = shots


# --- A ogni passo -------------------------------------------------------------------

## Prima di muovere one da before a one.asked: decide dove va. Falso = il colpo finisce qui.
func steer(one: FruitShots.Shot, before: float) -> bool:
	var road: ShotRoad = one.road
	if road.index() != one.leg:
		one.leg = road.index()
		_begin(one)
	match road.piece().kind:
		ShotRoad.Leg.SEEK:
			_seek(one, before)
		ShotRoad.Leg.BOUNCE:
			_edge(one, before)
		ShotRoad.Leg.HIDE:
			if road.left(one.asked) <= 0.0:
				_appear(one)
		ShotRoad.Leg.FALL:
			return _shots.sky().fall(one, before)
		ShotRoad.Leg.GUARD:
			road.guarded = tamer
			# Il suo tempo è finito senza nessuno da colpire.
			if road.left(one.asked) <= 0.0:
				return false
	return true


func _begin(one: FruitShots.Shot) -> void:
	var piece: ShotRoad.Piece = one.road.piece()
	one.bounces_left = 0
	one.looked = -1.0
	if piece.kind == ShotRoad.Leg.BOUNCE:
		one.bounces_left = piece.step.rounds
	elif piece.kind == ShotRoad.Leg.GUARD:
		one.road.guarded = tamer
		piece.angle = _turn_of * GOLDEN
		_turn_of += 1


func _seek(one: FruitShots.Shot, before: float) -> void:
	if _shots.horde == null:
		return
	var with: FruitConfig = _shots.config
	var since: float = before if one.looked < 0.0 else one.looked
	if one.looked >= 0.0 and _shots.active_count() > with.crowd and one.asked - since < with.seek_every:
		return
	one.looked = one.asked
	var ahead: Vector2 = one.direction * with.seek_ahead
	if one.number > 0:
		ahead += one.direction.orthogonal() * with.seek_aside * (1.0 if one.number % 2 == 1 else -1.0)
	var foe: Vector2 = _shots.horde.nearest_enemy_position(one.at + ahead, with.seek_sight)
	if not foe.is_finite() or foe.distance_to(one.at) < FruitShots.JUMP_CLEARANCE:
		return
	var most: float = deg_to_rad(one.road.piece().step.turn) * (one.asked - since) / one.speed
	one.road.bend(before, one.at, rotate_toward(one.direction.angle(), (foe - one.at).angle(), most))


# --- Rimbalzi -------------------------------------------------------------------------

## Ha toccato un nemico in place: se può rimbalza verso un altro. Falso = non sta rimbalzando.
func bounce_off(one: FruitShots.Shot, place: Vector2) -> bool:
	if one.bounces_left <= 0 or one.road.now_leg != ShotRoad.Leg.BOUNCE:
		return false
	var far: float = one.volley.shot.reach * one.volley.reach
	one.stops.append(place)
	var next: Vector2 = _shots.fresh_foe(place, one.direction.angle(), far, one.number, one.stops)
	if not next.is_finite():
		next = _shots.next_foe(place, one.direction.angle(), far, one.number)
	# Nessun altro: torna indietro di sbieco.
	var heading: float = (next - one.at).angle() if next.is_finite() else one.direction.angle() + PI - _shots.config.bounce_slant
	_bounce(one, one.asked, one.at, heading)
	var touched: Dictionary[int, bool] = one.attack.trace.touched
	one.attack.trace.touched = {touched.keys()[-1]: true}
	return true


## Contro una roccia o il bordo della mappa, in place. Falso = non può.
func bounce_back(one: FruitShots.Shot, place: Vector2) -> bool:
	if one.bounces_left <= 0 or one.road.now_leg != ShotRoad.Leg.BOUNCE:
		return false
	var at: Vector2 = place - one.direction * 0.05
	var out: Vector2 = Vector2.ZERO
	for k: int in FEELERS:
		var way: Vector2 = Vector2.from_angle(TAU * k / FEELERS)
		out += way * at.distance_to(_shots.map_shape.shot_end(at, at + way * FEEL))
	if out.length() < 0.01:
		return false
	_reflect(one, one.asked, at, out.normalized())
	return true


# Il bordo dello schermo: chi c'era dentro ci resta.
func _edge(one: FruitShots.Shot, before: float) -> void:
	if one.bounces_left <= 0 or view.size() < 3 or not Geometry2D.is_point_in_polygon(one.at, view):
		return
	var next: Vector2 = one.at + one.direction * (one.asked - before)
	if Geometry2D.is_point_in_polygon(next, view):
		return
	for k: int in view.size():
		var a: Vector2 = view[k]
		var b: Vector2 = view[(k + 1) % view.size()]
		if Geometry2D.segment_intersects_segment(one.at, next, a, b) != null:
			_reflect(one, before, one.at, (b - a).orthogonal().normalized())
			one.attack.trace.touched.clear()
			return


func _reflect(one: FruitShots.Shot, travelled: float, at: Vector2, normal: Vector2) -> void:
	var way: Vector2 = one.direction.bounce(normal)
	# Un angolo stretto lo rimanderebbe dentro: allora va via dritto.
	if way.dot(normal) * one.direction.dot(normal) > 0.0:
		way = -one.direction
	_bounce(one, travelled, at, way.angle())


func _bounce(one: FruitShots.Shot, travelled: float, at: Vector2, heading: float) -> void:
	one.bounces_left -= 1
	one.at = at
	one.direction = Vector2.from_angle(heading)
	one.road.bend(travelled, at, heading)
	one.road.extend(travelled, one.volley.shot.reach * one.volley.reach * one.road.piece().step.reach)
	one.length = one.road.length()


# --- Sparire ----------------------------------------------------------------------------

# Riappare addosso a un nemico a caso a portata del mostro, uno diverso per copia; se non c'è
# nessuno, alla portata.
func _appear(one: FruitShots.Shot) -> void:
	var reach: float = one.volley.shot.reach * one.volley.reach
	var next: ShotRoad.Piece = one.road.next_piece()
	var foe: Vector2 = Vector2.INF
	if _shots.horde != null:
		for n: int in TRIES:
			var spot: Vector2 = one.home + Vector2.from_angle(randf() * TAU) * reach * sqrt(randf())
			var found: Vector2 = _shots.horde.nearest_enemy_position(spot, reach)
			if not found.is_finite() or found.distance_to(one.home) > reach + 0.5:
				continue
			foe = found
			if not FruitShots.is_near(found, one.volley.taken):
				break
		if not foe.is_finite():
			foe = _shots.horde.nearest_enemy_position(one.home, reach)
		if FruitShots.is_near(foe, one.volley.taken):
			# A caso è capitato sempre chi è già preso: si guarda tutto attorno, spicchio per spicchio.
			for slice: int in SLICES:
				var found: Vector2 = _shots.horde.nearest_enemy_position(one.home + Vector2.from_angle(next.angle + TAU * slice / SLICES) * reach * 0.6, reach * 0.4)
				if found.is_finite() and not FruitShots.is_near(found, one.volley.taken):
					foe = found
					break
	var heading: float = next.angle
	var middle: Vector2 = foe if foe.is_finite() else one.home + Vector2.from_angle(heading) * reach
	if foe.is_finite():
		one.volley.taken.append(foe)
		if foe.distance_to(one.home) > 0.5:
			heading = (foe - one.home).angle()
	# Un'onda si apre da lì, gli altri gli passano attraverso.
	var start: Vector2 = middle if one.volley.shot.spreads else middle - Vector2.from_angle(heading) * minf(next.length, ShotRoad.APPEARS_FOR) * 0.5
	one.road.next_from(start, heading)
	one.at = start
	one.direction = Vector2.from_angle(heading)
	one.asked_home = one.home
	one.asked_swell = 0.0


# --- In guardia ----------------------------------------------------------------------------

## Ogni fotogramma, prima di muovere i colpi (active in volo): scatta chi deve.
func watch(sim_delta: float, shots: Array[FruitShots.Shot], active: int) -> void:
	_dart_left -= sim_delta
	_guards.clear()
	var ready: FruitShots.Shot = null
	var threat: Vector2 = Vector2.INF
	for i: int in active:
		var one: FruitShots.Shot = shots[i]
		if not is_on_guard(one):
			continue
		if _guards.is_empty() and _shots.horde != null:
			threat = _shots.horde.nearest_enemy_position(tamer, _shots.config.guard_range)
		_guards[one.attack.source] = _guards.get(one.attack.source, 0) + 1
		if threat.is_finite() and (ready == null or one.at.distance_squared_to(threat) < ready.at.distance_squared_to(threat)):
			ready = one
	if ready != null and _dart_left <= 0.0:
		_dart_left = _shots.config.guard_gap
		_dart(ready, threat)
	for source: int in _guards:
		_thin(source, shots, active)


## Se gira attorno al domatore, ad aspettare.
static func is_on_guard(one: FruitShots.Shot) -> bool:
	return one.travelled > 0.0 and one.road.now_leg == ShotRoad.Leg.GUARD and one.road.piece().kind == ShotRoad.Leg.GUARD


# Sono troppi: chi aspetta da più tempo scatta verso il più vicino che trova, o via.
func _thin(source: int, shots: Array[FruitShots.Shot], active: int) -> void:
	var count: int = _guards[source]
	while true:
		var oldest: FruitShots.Shot = null
		for i: int in active:
			var one: FruitShots.Shot = shots[i]
			if one.attack.source == source and is_on_guard(one) and (oldest == null or one.serial < oldest.serial):
				oldest = one
		if oldest == null or count <= oldest.road.piece().step.guards:
			return
		count -= 1
		var foe: Vector2 = _shots.horde.nearest_enemy_position(oldest.at, oldest.volley.shot.reach * oldest.volley.reach) if _shots.horde != null else Vector2.INF
		_dart(oldest, foe if foe.is_finite() else oldest.at * 2.0 - tamer)


func _dart(one: FruitShots.Shot, toward: Vector2) -> void:
	# Chi gli gira attorno può essere dentro una roccia: allora parte da più vicino a lui.
	var at: Vector2 = _shots.map_shape.shot_end(tamer, one.at) if _shots.map_shape != null else one.at
	if not one.road.skip(one.asked):
		return
	one.road.next_from(at, (toward - at).angle())
	one.road.go(one.asked + 0.001, one.home)
	one.length = one.road.length()
	one.travelled = one.asked
	one.lap = one.road.now_lap
	one.attack.trace.touched.clear()
	one.at = at
	one.direction = (toward - at).normalized()
