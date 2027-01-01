class_name HordeStones
extends RefCounted
## I sassi del casuario (GaugeData.Fill.STONES): dove sono, chi rotola e chi prende. Con loro No Stone
## Unturned, Di sponda e Lo senti nelle ossa. È un pezzo dell'orda: i segnali sono i suoi.

## Quanto corre un sasso, quanto è più svelto con la coda, e a che parte della velocità arriva in fondo.
const SPEED: float = 17.0
const LASHED: float = 1.5
const SLOWEST: float = 0.3
## Un calcio che ne prende tanti conta per l'impresa.
const LONG_KICK: int = 6
## Quanto salta un sasso con Lo senti nelle ossa, e per quanto.
const HOP: float = 0.45
const HOP_SECONDS: float = 0.4
## In quanto spazio si ammucchiano.
const HEAP: float = 0.7

class Stone:
	var owner: int = -1
	var at: Vector2
	var from: Vector2
	var way: Vector2 = Vector2.ZERO
	## Quanta strada gli manca, e quanta ne aveva (0 = è fermo).
	var road: float = 0.0
	var full: float = 0.0
	var turned: float = 0.0
	var hop: float = 0.0
	var attack: AttackInfo
	var radius: float = 0.55
	var seen: Dictionary[int, bool] = {}
	var bounced: bool = false
	## No Stone Unturned: quante volte ognuno è già stato preso, in comune fra tutti i sassi del lancio.
	var shared: Dictionary[int, int] = {}
	var lashed: bool = false

	func rolls() -> bool:
		return road > 0.0

var _horde: Horde
var stones: Array[Stone] = []
var bankers: Dictionary[int, PassiveData] = {}
var feelers: Dictionary[int, PassiveData] = {}
var _told: Dictionary[int, Vector2i] = {}
var _seen: bool = false


func _init(horde: Horde) -> void:
	_horde = horde


# --- Come nascono e come partono ------------------------------------------------

## Un sasso nuovo di m in at; se sono più di most sparisce il più vecchio.
func dig(m: int, at: Vector2, most: int) -> void:
	var fresh: Stone = Stone.new()
	fresh.owner = m
	fresh.at = _horde._kept_free(at, fresh.radius, false)
	stones.append(fresh)
	var own: Array = stones.filter(func(stone: Stone) -> bool: return stone.owner == m)
	for k: int in own.size() - most:
		stones.erase(own[k])


## Il sasso fermo di m più vicino ad at, entro reach (null = nessuno).
func nearest(m: int, at: Vector2, reach: float) -> Stone:
	var best: Stone = null
	for stone: Stone in stones:
		if (m < 0 or stone.owner == m) and not stone.rolls() and stone.at.distance_to(at) <= reach and (best == null or stone.at.distance_to(at) < best.at.distance_to(at)):
			best = stone
	return best


## Il sasso parte verso il punto toward, per road unità di strada, col colpo attack.
func kick(stone: Stone, toward: Vector2, road: float, attack: AttackInfo) -> void:
	var way: Vector2 = toward - stone.at
	stone.way = way.normalized() if way.length_squared() > 0.0001 else Vector2.RIGHT
	stone.from = stone.at
	stone.road = road
	stone.full = road
	stone.attack = attack
	stone.radius = attack.stone_radius if attack.stone_radius > 0.0 else stone.radius
	stone.seen = {}
	stone.shared = {}
	stone.bounced = false
	stone.lashed = false
	if attack.technique == null:
		_horde._notes.count(&"STONES_KICKED", stone.owner)


## No Stone Unturned: tutti i sassi di m corrono verso at, da dovunque siano.
func converge(m: int, at: Vector2, attack: AttackInfo) -> void:
	var shared: Dictionary[int, int] = {}
	var own: Array = stones.filter(func(stone: Stone) -> bool: return stone.owner == m)
	for k: int in own.size():
		var stone: Stone = own[k]
		var spot: Vector2 = at + Vector2.from_angle(TAU * k / own.size()) * HEAP
		kick(stone, spot, maxf(stone.at.distance_to(spot), 0.5), attack)
		stone.shared = shared
		stone.lashed = true


## No Stone Unturned lanciata adesso su at, coi nemici fermi dove sono: [chi, dopo quanti secondi, dove], in ordine di tempo.
func path(m: int, at: Vector2) -> Array[Array]:
	var out: Array[Array] = []
	var own: Array = stones.filter(func(stone: Stone) -> bool: return stone.owner == m)
	for k: int in own.size():
		var from: Vector2 = own[k].at
		var way: Vector2 = at + Vector2.from_angle(TAU * k / own.size()) * HEAP - from
		var road: float = maxf(way.length(), 0.5)
		way = way.normalized() if way.length_squared() > 0.0001 else Vector2.RIGHT
		for i: int in _horde._mixed.around(from + way * road * 0.5, road * 0.5 + own[k].radius):
			var along: float = clampf((_horde._pos[i] - from).dot(way), 0.0, road)
			if not _horde._is_airborne(i) and _horde._pos[i].distance_to(from + way * along) <= own[k].radius + _horde._radius[i]:
				out.append([i, maxf(along - own[k].radius - _horde._radius[i], 0.0) / (SPEED * LASHED), _horde._pos[i]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
	return out


## La mossa attack di un compagno, che spinge, ha preso anche i sassi fermi nella sua area: partono anche loro.
func pushed(shape: TechniqueData.Shape, a: Vector2, direction: Vector2, length: float, size: float, half_angle: float, attack: AttackInfo) -> void:
	for stone: Stone in stones:
		if stone.rolls() or stone.owner == attack.source or not _covers(stone, shape, a, direction, length, size, half_angle):
			continue
		var own: AttackInfo = _kicks.get(stone.owner)
		if own == null:
			continue
		var away: Vector2 = direction if shape != TechniqueData.Shape.CIRCLE and direction != Vector2.ZERO else stone.at - a
		kick(stone, stone.at + (away if away.length_squared() > 0.0001 else Vector2.RIGHT), _roads.get(stone.owner, 6.0), own)


# Il calcio di ogni casuario, e quanto lontano va: lo dice la Squadra.
var _kicks: Dictionary[int, AttackInfo] = {}
var _roads: Dictionary[int, float] = {}


func taught(m: int, attack: AttackInfo, road: float) -> void:
	_kicks[m] = attack
	_roads[m] = road


func _covers(stone: Stone, shape: TechniqueData.Shape, a: Vector2, direction: Vector2, length: float, size: float, half_angle: float) -> bool:
	var rel: Vector2 = stone.at - a
	match shape:
		TechniqueData.Shape.LINE:
			var along: float = rel.dot(direction)
			return along >= -stone.radius and along <= length + stone.radius and absf(rel.cross(direction)) <= size * 0.5 + stone.radius
		TechniqueData.Shape.CONE:
			return rel.length() <= length + stone.radius and absf(direction.angle_to(rel)) <= half_angle + 0.1
	return rel.length() <= size + stone.radius


# --- La corsa -----------------------------------------------------------------

func advance(sim_delta: float) -> void:
	if stones.is_empty() and not _seen:
		return
	for stone: Stone in stones:
		stone.hop = maxf(stone.hop - sim_delta, 0.0)
		if stone.rolls() and sim_delta > 0.0:
			_roll(stone, sim_delta)
	_tell()


func _roll(stone: Stone, sim_delta: float) -> void:
	var pace: float = SPEED * (LASHED if stone.lashed else lerpf(SLOWEST, 1.0, sqrt(clampf(stone.road / maxf(stone.full, 0.01), 0.0, 1.0))))
	var step: float = minf(pace * sim_delta, stone.road)
	var next: Vector2 = stone.at + stone.way * step
	var stopped: bool = false
	if _horde.map_shape != null:
		var end: Vector2 = _horde.map_shape.shot_end(stone.at, next)
		stopped = end.distance_to(next) > 0.01
		next = end
	elif _horde.arena != null:
		var edge: float = _horde.arena.size * 0.5 - stone.radius
		if absf(next.x) > edge or absf(next.y) > edge:
			stopped = true
			next = next.clamp(Vector2(-edge, -edge), Vector2(edge, edge))
	if not stopped and _meets_wall(stone, next):
		stopped = true
		next = stone.at
	var struck: PackedInt32Array = _horde._mixed.around((stone.at + next) * 0.5, step * 0.5 + stone.radius)
	var was: Vector2 = stone.at
	stone.turned += step / maxf(stone.radius, 0.1)
	stone.at = next
	stone.road -= step
	var wall: int = -1
	for i: int in struck:
		var uid: int = _horde._uid[i]
		if stone.seen.has(uid) or _horde._is_airborne(i):
			continue
		# Il cerchio attorno al passo è più largo del sasso: conta solo chi il sasso tocca davvero, a qualunque fps.
		if Geometry2D.get_closest_point_to_segment(_horde._pos[i], was, next).distance_to(_horde._pos[i]) > stone.radius + _horde._radius[i]:
			continue
		stone.seen[uid] = true
		if _horde._elite_id[i] >= 0:
			wall = i
		_hit(stone, i, uid)
	if wall >= 0 and not stone.lashed:
		stopped = true
		var out: Vector2 = stone.at - _horde._pos[wall]
		stone.at = _horde._pos[wall] + (out.normalized() if out.length_squared() > 0.0001 else -stone.way) * (_horde._radius[wall] + stone.radius)
	if stopped and not _rebound(stone, wall):
		stone.road = 0.0
	if stone.road <= 0.001:
		_rest(stone)


# Contro un muro della squadra il sasso si ferma.
func _meets_wall(stone: Stone, next: Vector2) -> bool:
	for k: int in _horde._bar_count:
		var was: Vector2 = stone.at - _horde._bar_center[k]
		var now: Vector2 = next - _horde._bar_center[k]
		if _horde._bar_ring[k] == 1:
			if (was.length() < _horde._bar_half[k]) != (now.length() < _horde._bar_half[k]):
				return true
		elif was.dot(_horde._bar_normal[k]) * now.dot(_horde._bar_normal[k]) < 0.0 and absf(now.dot(_horde._bar_dir[k])) <= _horde._bar_half[k]:
			return true
	return false


func _hit(stone: Stone, i: int, uid: int) -> void:
	var before: int = stone.shared.get(uid, 0)
	var hit: AttackInfo = stone.attack
	if stone.lashed:
		stone.shared[uid] = before + 1
		if before > 0:
			hit = stone.attack.with_damage(stone.attack.damage * stone.attack.technique.again_share)
			hit.technique = stone.attack.technique
	hit.single_target = true
	hit.source = stone.owner
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.01, hit)


# Di sponda: invece di fermarsi va sul più vicino che non ha ancora preso. Una volta per calcio.
func _rebound(stone: Stone, wall: int) -> bool:
	if stone.bounced or stone.lashed or not bankers.has(stone.owner):
		return false
	var best: int = -1
	for i: int in _horde._mixed.around(stone.at, bankers[stone.owner].radius):
		if i != wall and not stone.seen.has(_horde._uid[i]) and (best < 0 or _horde._pos[i].distance_to(stone.at) < _horde._pos[best].distance_to(stone.at)):
			best = i
	if best < 0:
		return false
	stone.bounced = true
	stone.way = stone.at.direction_to(_horde._pos[best])
	stone.road = maxf(stone.road, stone.full * 0.6)
	_horde.stone_bounced.emit(stone.at)
	return true


func _rest(stone: Stone) -> void:
	stone.road = 0.0
	stone.at = _horde._kept_free(stone.at, stone.radius, false)
	if stone.attack != null and stone.attack.technique == null and stone.seen.size() >= LONG_KICK:
		_horde._notes.count(&"LONG_KICK", stone.owner)
	stone.seen = {}


# --- Lo senti nelle ossa --------------------------------------------------------

## Un élite sta per attaccare: i sassi fermi di chi ha la passiva saltano e sbilanciano chi hanno attorno.
func tremble() -> void:
	for stone: Stone in stones:
		if stone.rolls() or not feelers.has(stone.owner):
			continue
		var passive: PassiveData = feelers[stone.owner]
		stone.hop = HOP_SECONDS
		var shake: AttackInfo = AttackInfo.new(0.0, null, false)
		shake.leaves_mark = false
		shake.source = stone.owner
		shake.unbalance_seconds = passive.seconds
		shake.unbalance_falls = 1
		_horde._set_hitter(stone.owner, null)
		for i: int in _horde._mixed.around(stone.at, passive.radius):
			_horde._apply_attack_states(i, shake)
			_horde._write_look(i)


# --- Da fuori -----------------------------------------------------------------

func _tell() -> void:
	var marks: Array[Array] = []
	var held: Dictionary[int, Vector2i] = {}
	for m: int in _kicks:
		held[m] = Vector2i.ZERO
	for stone: Stone in stones:
		var lift: float = sin(PI * stone.hop / HOP_SECONDS) * HOP
		var color: Color = stone.attack.attack_type.color if stone.attack != null and stone.attack.attack_type != null and stone.rolls() else _earth.color
		marks.append([stone.at, lift, stone.turned, color, stone.rolls(), stone.owner])
		held[stone.owner] = held.get(stone.owner, Vector2i.ZERO) + Vector2i(1, 0 if stone.rolls() else 1)
	for m: int in held:
		if _told.get(m, Vector2i(-1, -1)) != held[m]:
			if held[m].y > _told.get(m, Vector2i.ZERO).y:
				_horde._notes.count(&"STONES_RESTING", m, held[m].y)
			_told[m] = held[m]
			_horde.stones_counted.emit(m, held[m].x, held[m].y)
	_horde.stones_told.emit(marks)
	_seen = not stones.is_empty()


var _earth: TypeData = load("res://data/types/earth.tres")


func forget(m: int) -> void:
	stones = stones.filter(func(stone: Stone) -> bool: return stone.owner != m)
	_kicks.erase(m)
	_told.erase(m)
	_seen = true


func clear() -> void:
	stones.clear()
	_told.clear()
	_seen = true
