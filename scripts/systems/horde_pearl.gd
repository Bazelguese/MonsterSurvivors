class_name HordePearl
extends RefCounted
## Quello che la perla del serpente delle correnti (GaugeData.Fill.PEARL) fa ai nemici: chi solleva la mossa di chi ce l'ha,
## chi resta sospeso in tondo (Pearls Before Swine), il giro dei mostri con la figura che si chiude (Come Full Circle), la
## folata (Al volo) e la pioggia (Pioggia). È un pezzo dell'orda: i segnali sono i suoi.

## Quanto in alto resta chi è sollevato, e in quanto ci arriva.
const HEIGHT: float = 1.5
const RISE: float = 0.22
## In tondo: gradi al secondo.
const SWIRL: float = 130.0
## Ogni quanto la pioggia bagna chi è entrato nello schermo.
const RAIN_TICK: float = 0.2

## La perla caduta in mezzo ai nemici: chi gira, e per quanto.
class Toss:
	var owner: int = -1
	var at: Vector2 = Vector2.ZERO
	var left: float = 0.0
	var who: PackedInt32Array = PackedInt32Array()

## Il giro della perla: i tratti da fare (HordePearl.legs), quanti giri, e chi alla fine è per aria.
class Run:
	var owner: int = -1
	var ring: PackedVector2Array = PackedVector2Array()
	var stretches: Array[Array] = []
	var lap_seconds: float = 0.0
	var laps: int = 1
	var width: float = 1.0
	var first: AttackInfo
	var again: AttackInfo
	var slam: AttackInfo
	var slam_seconds: float = 0.0
	var time: float = 0.0
	var next: int = 0
	var held: Dictionary[int, bool] = {}
	var falls_in: float = -1.0

var _horde: Horde
var tosses: Array[Toss] = []
var runs: Array[Run] = []
var rains: Dictionary[int, float] = {}
var _rain_type: TypeData
var _tick: float = 0.0
# Chi è appena stato sollevato: la spinta dello stesso colpo non lo porta via.
var _fresh: PackedInt32Array = PackedInt32Array()


func _init(horde: Horde) -> void:
	_horde = horde


## Un giro di ring (chiuso) a speed: [quando la perla è a metà del tratto, da dove, fin dove], un tratto dopo l'altro.
static func legs(ring: PackedVector2Array, speed: float) -> Array[Array]:
	var out: Array[Array] = []
	var time: float = 0.0
	for k: int in ring.size():
		var a: Vector2 = ring[k]
		var b: Vector2 = ring[(k + 1) % ring.size()]
		var seconds: float = a.distance_to(b) / maxf(speed, 0.1)
		if seconds > 0.0:
			out.append([time + seconds * 0.5, a, b])
		time += seconds
	return out


## Chi prende un giro di ring largo width, o sta dentro la figura.
func caught(ring: PackedVector2Array, width: float) -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	for i: int in _horde._count:
		if _horde._hp[i] <= 0.0:
			continue
		if ring.size() > 2 and Geometry2D.is_point_in_polygon(_horde._pos[i], ring):
			out[i] = true
			continue
		for k: int in ring.size():
			if Geometry2D.get_closest_point_to_segment(_horde._pos[i], ring[k], ring[(k + 1) % ring.size()]).distance_to(_horde._pos[i]) <= width * 0.5 + _horde._radius[i]:
				out[i] = true
				break
	return out


# --- Per aria -----------------------------------------------------------------

## Solleva il nemico i per seconds (source = di chi è la perla). Un élite no: resta fermo un attimo. Vero se è salito.
func lift(i: int, source: int, seconds: float) -> bool:
	if _horde._elite_id[i] >= 0:
		_horde._apply_statuses(i, 0.0, 0.0, seconds * _horde._effect_share(i))
		return false
	if _horde._hp[i] <= 0.0 or _horde._state[i] == Horde.STATE_DOWNED or _horde._is_airborne(i) or _horde._bell.inside[i] >= 0:
		return false
	_horde._lift_left[i] = seconds
	_horde._lift_total[i] = seconds
	_horde._lift_height[i] = HEIGHT
	_horde._lift_rise[i] = minf(RISE, seconds * 0.5)
	_horde._lift_source[i] = source
	_horde._knock[i] = Vector2.ZERO
	_horde._m33a_on = true
	_fresh.append(_horde._uid[i])
	return true


## Prima del colpo di chi ha la perla: il segno di chi l'aveva prima, se il nemico i non ne ha uno (Sa di te).
func marks(i: int, attack: AttackInfo, element: TypeData) -> void:
	if element == null or element == attack.attack_type or _horde._mark[i] != 0:
		return
	var mark: int = _horde._type_index.get(element, 0)
	if mark != 0:
		_horde._set_mark(i, mark, 1.0, attack.affinity, 0, true)


## Pearls Before Swine: la perla cade in at. Chi c'è, dal più vicino, resta sospeso in tondo; un élite la guarda.
func toss(m: int, at: Vector2, radius: float, attack: AttackInfo) -> void:
	var move: TechniqueData = attack.technique
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, radius, attack)
	_horde._set_hitter(m, move)
	var pearl: Toss = Toss.new()
	pearl.owner = m
	pearl.at = at
	pearl.left = move.duration
	var near: Array = Array(_horde._mixed.around(at, radius))
	near.sort_custom(func(i: int, j: int) -> bool: return _horde._pos[i].distance_squared_to(at) < _horde._pos[j].distance_squared_to(at))
	for i: int in near:
		if _horde._elite_id[i] >= 0:
			_horde._apply_statuses(i, move.slow_fraction, move.slow_seconds, 0.0)
		elif pearl.who.size() < move.hangs and lift(i, m, move.duration):
			pearl.who.append(_horde._uid[i])
	tosses.append(pearl)
	_horde.pearl_caught.emit(m, pearl.who.size(), at, radius, move.duration)


## Al volo: chi la prende al volo muove il vento. Spinge via chi sta entro radius da at.
func gust(m: int, at: Vector2, radius: float, push: float) -> void:
	var wind: AttackInfo = AttackInfo.new(0.0, null, false)
	wind.leaves_mark = false
	wind.source = m
	wind.knockback = push
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, radius, wind)


## Pioggia: per seconds chi si vede ha il segno di element.
func rain(m: int, element: TypeData, seconds: float) -> void:
	_rain_type = element
	rains[m] = maxf(rains.get(m, 0.0), seconds)
	_tick = 0.0


# --- Come Full Circle ---------------------------------------------------------

func circuit(m: int, move: TechniqueData, attack: AttackInfo) -> void:
	if move.circuit.size() < 2:
		return
	var run: Run = Run.new()
	run.owner = m
	run.ring = move.circuit.duplicate()
	run.stretches = legs(run.ring, move.dash_speed)
	for k: int in run.ring.size():
		run.lap_seconds += run.ring[k].distance_to(run.ring[(k + 1) % run.ring.size()]) / maxf(move.dash_speed, 0.1)
	run.laps = maxi(move.laps, 1)
	run.width = move.width
	run.first = attack
	run.again = attack.with_damage(attack.damage)
	run.again.can_react = false
	run.again.technique = move
	run.slam = attack.with_damage(attack.damage * move.slam_share)
	run.slam.can_react = false
	run.slam.technique = move
	run.slam_seconds = move.slam_seconds
	runs.append(run)


func _fly(run: Run, sim_delta: float) -> bool:
	run.time += sim_delta
	if run.falls_in >= 0.0:
		run.falls_in -= sim_delta
		if run.falls_in > 0.0:
			return true
		_slam(run)
		return false
	var many: int = run.stretches.size()
	while run.next < many * run.laps and run.time >= run.lap_seconds * floorf(float(run.next) / many) + float(run.stretches[run.next % many][0]):
		var stretch: Array = run.stretches[run.next % many]
		var blow: AttackInfo = run.first if run.next < many else run.again
		_horde.storm_shown.emit([PackedVector2Array([stretch[1], stretch[2]])] as Array[PackedVector2Array], blow)
		_horde.on_area_damage_requested(TechniqueData.Shape.LINE, stretch[1], stretch[2], run.width, blow)
		run.next += 1
	if run.time < run.lap_seconds * run.laps:
		_horde.pearl_moved.emit(run.owner, _along(run.ring, fposmod(run.time, run.lap_seconds) / run.lap_seconds))
		return true
	_horde.pearl_moved.emit(run.owner, Vector2.INF)
	if run.ring.size() < 3:
		return false
	# Tutto quello che sta dentro la figura va su.
	for i: int in _horde._count:
		if _horde._hp[i] > 0.0 and Geometry2D.is_point_in_polygon(_horde._pos[i], run.ring):
			run.held[_horde._uid[i]] = true
			lift(i, run.owner, run.slam_seconds)
	run.falls_in = run.slam_seconds
	_horde.pearl_closed.emit(run.owner, run.ring, run.slam_seconds)
	return true


# Dov'è la perla a share (0-1) del giro.
static func _along(ring: PackedVector2Array, share: float) -> Vector2:
	var total: float = 0.0
	for k: int in ring.size():
		total += ring[k].distance_to(ring[(k + 1) % ring.size()])
	var way: float = total * share
	for k: int in ring.size():
		var length: float = ring[k].distance_to(ring[(k + 1) % ring.size()])
		if way <= length:
			return ring[k].move_toward(ring[(k + 1) % ring.size()], way)
		way -= length
	return ring[0]


# E poi giù: un colpo solo a chi c'era.
func _slam(run: Run) -> void:
	var fallen: HordePicks = HordePicks.new()
	fallen.given = run.held
	run.slam.picks = fallen
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, run.ring[0], run.ring[0], run.width, run.slam)


# --- Il tempo -----------------------------------------------------------------

func advance(sim_delta: float) -> void:
	for uid: int in _fresh:
		var i: int = _index_of(uid)
		if i >= 0 and _horde._lift_left[i] > 0.0:
			_horde._knock[i] = Vector2.ZERO
	_fresh.clear()
	if sim_delta <= 0.0:
		return
	for k: int in range(runs.size() - 1, -1, -1):
		if not _fly(runs[k], sim_delta):
			runs.remove_at(k)
	for k: int in range(tosses.size() - 1, -1, -1):
		var pearl: Toss = tosses[k]
		pearl.left -= sim_delta
		for uid: int in pearl.who:
			var i: int = _index_of(uid)
			if i >= 0 and _horde._lift_left[i] > 0.0:
				_horde._pos[i] = _horde._kept_free(pearl.at + (_horde._pos[i] - pearl.at).rotated(deg_to_rad(SWIRL) * sim_delta), _horde._radius[i], true)
		if pearl.left <= 0.0:
			tosses.remove_at(k)
	if rains.is_empty():
		return
	_tick -= sim_delta
	if _tick <= 0.0:
		_tick = RAIN_TICK
		_wet()
	for m: int in rains.keys():
		rains[m] -= sim_delta
		if rains[m] <= 0.0:
			rains.erase(m)


func _wet() -> void:
	var mark: int = _horde._type_index.get(_rain_type, 0)
	for i: int in _horde._count if mark != 0 else 0:
		if _horde._hp[i] > 0.0 and _horde._mark[i] == 0 and _horde._is_in_view(_horde._pos[i], 0.0):
			_horde._set_mark(i, mark, 1.0, 1.0)


func _index_of(uid: int) -> int:
	var i: int = _horde._uid.find(uid)
	return i if i >= 0 and i < _horde._count and _horde._hp[i] > 0.0 else -1


func clear() -> void:
	tosses.clear()
	runs.clear()
	rains.clear()
	_fresh.clear()
