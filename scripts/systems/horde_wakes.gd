class_name HordeWakes
extends RefCounted
## Il calamaro volante nell'orda (GaugeData.Fill.WAKES): le scie di vento, che spingono chi c'è dentro; i
## vortici che nascono dove due si incrociano; la scia nera di Fly-by-Night e la nuvola di Sparisce nel nero,
## dove non si vede; e Perfect Storm (TechniqueData.Effect.STORM). È un pezzo dell'orda: i segnali sono i suoi.

## Un incrocio vale se è almeno a tanto da tutti e quattro i capi.
const INSIDE: float = 0.6
## Ogni quanto un vortice ferisce, quanto tira, e quanto vicino al centro si fermano.
const HURT_EVERY: float = 0.5
const PULL: float = 5.0
const ROOM: float = 0.35
## Quanto male fa ogni giro dei vortici di Perfect Storm, rispetto al suo colpo.
const STORM_TURN: float = 0.3
## Per quanto resta abbagliato chi esce dal buio.
const BLIND: float = 0.6

class Wake:
	var owner: int = -1
	var a: Vector2
	var b: Vector2
	var way: Vector2
	var width: float = 0.7
	var roll: float = 0.0
	var haste: float = 0.0
	var left: float = 0.0
	var total: float = 1.0
	## Quanto in fretta si allunga, e fin dove è arrivata.
	var speed: float = 18.0
	var tip: float = 0.0
	var dark: bool = false
	var slow: float = 0.0
	var affinity: float = 1.0

	func length() -> float:
		return a.distance_to(b)

	func end() -> Vector2:
		return a + way * minf(tip, length())

class Whirl:
	var owner: int = -1
	var at: Vector2
	var radius: float = 2.2
	var wait: float = 0.0
	var left: float = 2.0
	var total: float = 2.0
	var pull: float = PULL
	var hurt_in: float = 0.0
	var blow: AttackInfo
	var big: bool = false

class Cloud:
	var owner: int = -1
	var at: Vector2
	var radius: float = 3.0
	var left: float = 3.0
	var total: float = 3.0

var _horde: Horde
var wakes: Array[Wake] = []
var whirls: Array[Whirl] = []
var clouds: Array[Cloud] = []
## Chi ha già tagliato ogni calamaro in questa traversata.
var _cut: Dictionary[int, Dictionary] = {}
var _counted: Dictionary[int, int] = {}
var _holders: Dictionary[int, bool] = {}
var _seen: bool = false


func _init(horde: Horde) -> void:
	_horde = horde


# --- La traversata ------------------------------------------------------------

## Il calamaro m passa da a a b: taglia chi trova, una volta per traversata (first = ne comincia una).
func crossed(m: int, a: Vector2, b: Vector2, width: float, blow: AttackInfo, first: bool) -> void:
	if first or not _cut.has(m):
		_cut[m] = {}
	var cut: Dictionary = _cut[m]
	blow.single_target = true
	for i: int in _horde._mixed.around((a + b) * 0.5, a.distance_to(b) * 0.5 + width * 0.5):
		var uid: int = _horde._uid[i]
		if cut.has(uid) or Geometry2D.get_closest_point_to_segment(_horde._pos[i], a, b).distance_to(_horde._pos[i]) > width * 0.5 + _horde._radius[i]:
			continue
		cut[uid] = true
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.01, blow)


# --- Le scie ------------------------------------------------------------------

## Una scia nuova di m; se ne ha più di most sparisce la più vecchia. blow = quanto fanno i vortici che nascono.
func drop(wake: Wake, most: int, gauge: GaugeData, blow: AttackInfo) -> void:
	wake.way = wake.a.direction_to(wake.b)
	if wake.length() < 0.5:
		return
	for other: Wake in wakes:
		var at: Vector2 = crossing(wake, other)
		if at.is_finite():
			_spin(wake.owner, at, gauge.reach, gauge.seconds_each, PULL, blow, wake.a.distance_to(at) / wake.speed, false)
	wakes.append(wake)
	var own: Array = wakes.filter(func(one: Wake) -> bool: return one.owner == wake.owner)
	for k: int in own.size() - most:
		wakes.erase(own[k])
	_holders[wake.owner] = true


## Dove due scie si tagliano davvero (INF = non si tagliano).
static func crossing(one: Wake, other: Wake) -> Vector2:
	var hit: Variant = Geometry2D.segment_intersects_segment(one.a, one.b, other.a, other.b)
	if hit == null:
		return Vector2.INF
	var at: Vector2 = hit
	for end: Vector2 in [one.a, one.b, other.a, other.b]:
		if at.distance_to(end) < INSIDE:
			return Vector2.INF
	return at


func _spin(m: int, at: Vector2, radius: float, seconds: float, pull: float, blow: AttackInfo, wait: float, big: bool) -> void:
	var made: Whirl = Whirl.new()
	made.owner = m
	made.at = at
	made.radius = radius
	made.wait = wait
	made.left = seconds
	made.total = seconds
	made.pull = pull
	made.blow = blow
	made.blow.tick_seconds = HURT_EVERY
	made.big = big
	whirls.append(made)
	_horde._notes.count(&"WHIRLS_BORN", m)
	_horde._notes.count(&"WHIRLS_AT_ONCE", m, whirls.size())


func darken(m: int, at: Vector2, radius: float, seconds: float) -> void:
	var made: Cloud = Cloud.new()
	made.owner = m
	made.at = at
	made.radius = radius
	made.left = seconds
	made.total = seconds
	clouds.append(made)


# --- Perfect Storm ------------------------------------------------------------

## Tutte le scie di m si alzano insieme: chi ci sta dentro prende il colpo, dove si incrociano nasce un vortice
## grande, poi si spengono.
func storm(m: int, move: TechniqueData, attack: AttackInfo) -> void:
	var own: Array[Wake] = wakes.filter(func(one: Wake) -> bool: return one.owner == m)
	attack.single_target = true
	var again: AttackInfo = attack.with_damage(attack.damage * move.again_share)
	again.can_react = false
	again.technique = move
	var struck: Dictionary[int, bool] = {}
	var shown: Array[PackedVector2Array] = []
	for wake: Wake in own:
		shown.append(PackedVector2Array([wake.a, wake.end()]))
		for uid: int in _inside(wake):
			var i: int = _horde._uid.find(uid)
			if i < 0 or i >= _horde._count or _horde._hp[i] <= 0.0:
				continue
			_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.01, again if struck.has(uid) else attack)
			struck[uid] = true
	for k: int in own.size():
		for j: int in k:
			var at: Vector2 = crossing(own[k], own[j])
			if at.is_finite():
				var turn: AttackInfo = attack.with_damage(attack.damage * STORM_TURN)
				turn.can_react = false
				turn.leaves_mark = false
				turn.single_target = false
				_spin(m, at, move.hit_radius * launch_size(move), move.duration, move.pull_speed, turn, 0.0, true)
	wakes = wakes.filter(func(one: Wake) -> bool: return one.owner != m)
	_horde.storm_shown.emit(shown, attack)


static func launch_size(move: TechniqueData) -> float:
	return maxf(move.launch_growth, 1.0)


func _inside(wake: Wake) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	var end: Vector2 = wake.end()
	for i: int in _horde._mixed.around((wake.a + end) * 0.5, wake.a.distance_to(end) * 0.5 + wake.width):
		if _horde._hp[i] > 0.0 and Geometry2D.get_closest_point_to_segment(_horde._pos[i], wake.a, end).distance_to(_horde._pos[i]) <= wake.width + _horde._radius[i]:
			out.append(_horde._uid[i])
	return out


## Chi prenderebbe adesso Perfect Storm di m: chi sta dentro le sue scie.
func reached(m: int) -> PackedInt32Array:
	var out: Dictionary[int, bool] = {}
	for wake: Wake in wakes:
		if wake.owner == m:
			for uid: int in _inside(wake):
				out[_horde._uid.find(uid)] = true
	return PackedInt32Array(out.keys())


# --- Il tempo -----------------------------------------------------------------

func advance(sim_delta: float) -> void:
	if wakes.is_empty() and whirls.is_empty() and clouds.is_empty() and not _seen:
		return
	if sim_delta > 0.0:
		for k: int in range(wakes.size() - 1, -1, -1):
			var wake: Wake = wakes[k]
			wake.tip = minf(wake.tip + wake.speed * sim_delta, wake.length())
			wake.left -= sim_delta
			if wake.left <= 0.0:
				wakes.remove_at(k)
			else:
				_blow(wake, sim_delta)
		for k: int in range(whirls.size() - 1, -1, -1):
			_turn(whirls[k], sim_delta)
			if whirls[k].left <= 0.0:
				whirls.remove_at(k)
		for k: int in range(clouds.size() - 1, -1, -1):
			var cloud: Cloud = clouds[k]
			cloud.left -= sim_delta
			for i: int in _horde._mixed.around(cloud.at, cloud.radius):
				_blind(i, cloud.owner)
			if cloud.left <= 0.0:
				clouds.remove_at(k)
	_tell()


func _blind(i: int, m: int) -> void:
	if _horde._elite_id[i] < 0 and _horde._wiles.ways[i] in [HordeWiles.Way.NONE, HordeWiles.Way.BAITED, HordeWiles.Way.DAZZLED]:
		_horde._wiles._dazzle(i, m, BLIND, false)


func _blow(wake: Wake, sim_delta: float) -> void:
	var end: Vector2 = wake.end()
	for i: int in _horde._mixed.around((wake.a + end) * 0.5, wake.a.distance_to(end) * 0.5 + wake.width):
		if Geometry2D.get_closest_point_to_segment(_horde._pos[i], wake.a, end).distance_to(_horde._pos[i]) > wake.width + _horde._radius[i]:
			continue
		if wake.dark:
			_blind(i, wake.owner)
			if _horde._elite_id[i] >= 0:
				_horde._set_hitter(wake.owner, null)
				_horde._apply_statuses(i, wake.slow * _horde._effect_share(i), 0.3, 0.0, true)
		if _horde._elite_id[i] < 0:
			_drag(i, _horde._pos[i] + wake.way * wake.roll * sim_delta)


# Il vento sposta il nemico i in to. Chi è inchiodato, o vola già via, no.
func _drag(i: int, to: Vector2) -> void:
	if _horde._pin_left[i] > 0.0 or _horde._is_airborne(i) or _horde._knock[i] != Vector2.ZERO:
		return
	_horde._pos[i] = _horde._kept_free(to, _horde._radius[i], _horde._floats(i))


func _turn(whirl: Whirl, sim_delta: float) -> void:
	if whirl.wait > 0.0:
		whirl.wait -= sim_delta
		return
	whirl.left -= sim_delta
	for i: int in _horde._mixed.around(whirl.at, whirl.radius):
		var gap: float = _horde._pos[i].distance_to(whirl.at)
		if _horde._elite_id[i] >= 0 or gap <= ROOM:
			continue
		var spun: Vector2 = whirl.at + (_horde._pos[i] - whirl.at).rotated(2.4 * sim_delta)
		_drag(i, spun.move_toward(whirl.at, minf(whirl.pull * sim_delta, gap - ROOM)))
		if _horde._locks != null:
			_horde._locks.moved(i, null, _horde._status[i])
		if not _horde._quills.skewerers.is_empty():
			_horde._quills.pushed(i)
	whirl.hurt_in -= sim_delta
	if whirl.hurt_in <= 0.0:
		whirl.hurt_in += HURT_EVERY
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, whirl.at, whirl.at, whirl.radius, whirl.blow)


# --- Da fuori -----------------------------------------------------------------

## Il calamaro m non c'è più: le sue scie restano finché durano, ma non contano.
func forget(m: int) -> void:
	_holders.erase(m)
	_counted.erase(m)
	_cut.erase(m)


func _tell() -> void:
	var held: Dictionary[int, int] = {}
	for m: int in _holders:
		held[m] = 0
	for wake: Wake in wakes:
		if held.has(wake.owner):
			held[wake.owner] += 1
	for m: int in held:
		if _counted.get(m, -1) != held[m]:
			_counted[m] = held[m]
			_horde.wakes_counted.emit(m, held[m])
	_seen = not (wakes.is_empty() and whirls.is_empty() and clouds.is_empty())
	_horde.wakes_told.emit(wakes, whirls, clouds)


func clear() -> void:
	wakes.clear()
	whirls.clear()
	clouds.clear()
	_cut.clear()
	_seen = true
