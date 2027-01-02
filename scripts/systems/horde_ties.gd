class_name HordeTies
extends RefCounted
## Joined at the Hip (planaria): i nemici legati si passano parte del danno e tutti gli stati. È un pezzo
## dell'orda: i segnali sono i suoi.

## Gli otto stati degli elementi, insieme.
const ELEMENTS: int = Horde.STATUS_SLOW | Horde.STATUS_ARMOR_BROKEN | Horde.STATUS_BURN | Horde.STATUS_UNBALANCED | Horde.STATUS_WEAKENED | Horde.STATUS_CONFUSED | Horde.STATUS_CHARGED | Horde.STATUS_CORRUPTED

## Chi è legato insieme: numero di ognuno -> per quanto ancora, e gli stati che gli altri hanno già da lui.
class Knot:
	var left: Dictionary[int, float] = {}
	var seen: Dictionary[int, int] = {}
	var total: float = 0.0
	var share: float = 0.0
	var source: int = -1

var _horde: Horde
var knots: Array[Knot] = []
## Per nemico: il suo nodo (null = libero).
var _knot: Array[Knot] = []
## I danni da passare agli altri: [nodo, numero di chi l'ha preso, quanto].
var _due: Array[Array] = []
var _passing: bool = false
var _told: bool = false


func _init(horde: Horde, capacity: int) -> void:
	_horde = horde
	_knot.resize(capacity)


func born(i: int) -> void:
	_knot[i] = null


func copied(i: int, last: int) -> void:
	_knot[i] = _knot[last]


func is_tied(i: int) -> bool:
	return _knot[i] != null


## Chi viene legato: gli élite, poi i più vicini al centro.
func chosen(center: Vector2, reach: float, count: int) -> PackedInt32Array:
	var found: Array[Vector2] = []
	for i: int in _horde._mixed.around(center, reach):
		if _horde._hp[i] > 0.0:
			found.append(Vector2(_horde._pos[i].distance_to(center) - (1000.0 if _horde._elite_id[i] >= 0 else 0.0), i))
	found.sort()
	var out: PackedInt32Array = PackedInt32Array()
	for k: int in mini(found.size(), count):
		out.append(int(found[k].y))
	return out


func bind(members: PackedInt32Array, move: TechniqueData, source: int) -> void:
	var knot: Knot = Knot.new()
	knot.share = move.tie_share
	knot.source = source
	knot.total = move.tie_seconds * move.affinity_time
	for i: int in members:
		if _horde._hp[i] <= 0.0:
			continue
		_loosen(i)
		_knot[i] = knot
		knot.left[_horde._uid[i]] = knot.total * _horde._effect_share(i)
		knot.seen[_horde._uid[i]] = 0
	if knot.left.size() > 1:
		knots.append(knot)
	else:
		for i: int in members:
			_knot[i] = null


func _loosen(i: int) -> void:
	if _knot[i] != null:
		_knot[i].left.erase(_horde._uid[i])
		_knot[i] = null


## Il nemico i ha perso damage di vita: ai suoi ne arriva una parte.
func hurt(i: int, damage: float) -> void:
	if not _passing and _knot[i] != null and damage > 0.0:
		_due.append([_knot[i], _horde._uid[i], damage])


func died(i: int) -> void:
	if _knot[i] != null:
		_horde._notes.count(&"TIED_FALLEN", _knot[i].source)
		_loosen(i)


func advance(sim_delta: float) -> void:
	if knots.is_empty() and not _told:
		return
	if sim_delta > 0.0:
		_pass_on()
	var ropes: Array[Array] = []
	for n: int in range(knots.size() - 1, -1, -1):
		var knot: Knot = knots[n]
		var members: PackedInt32Array = PackedInt32Array()
		for uid: int in knot.left.keys():
			var i: int = _horde._uid.find(uid)
			knot.left[uid] -= sim_delta
			if knot.left[uid] <= 0.0 or i < 0 or i >= _horde._count or _horde._hp[i] <= 0.0:
				knot.left.erase(uid)
				if i >= 0 and i < _horde._count:
					_knot[i] = null
			else:
				members.append(i)
		if members.size() < 2:
			for i: int in members:
				_knot[i] = null
			knots.remove_at(n)
			continue
		if sim_delta > 0.0:
			spread(_horde, members, knot.seen, knot.source)
		var spots: PackedVector2Array = PackedVector2Array()
		var left: float = 0.0
		for i: int in members:
			spots.append(_horde._pos[i])
			left = maxf(left, knot.left[_horde._uid[i]])
		ropes.append([spots, left / maxf(knot.total, 0.001), knot.source])
	_told = not ropes.is_empty()
	_horde.ties_told.emit(ropes)


func _pass_on() -> void:
	if _due.is_empty():
		return
	var all: Array[Array] = _due
	_due = []
	_passing = true
	for due: Array in all:
		var knot: Knot = due[0]
		_horde._set_hitter(knot.source, null)
		for uid: int in knot.left.keys():
			var i: int = _horde._uid.find(uid)
			if uid != due[1] and i >= 0 and i < _horde._count and _horde._hp[i] > 0.0:
				_horde._apply_damage(i, due[2] * knot.share, 0, false, 1.0, false)
	_passing = false


## Gli stati nuovi di ognuno passano a tutti gli altri. seen: per numero, quelli che gli altri hanno già avuto.
static func spread(horde: Horde, members: PackedInt32Array, seen: Dictionary[int, int], source: int) -> void:
	var fresh: PackedInt32Array = PackedInt32Array()
	for i: int in members:
		var now: int = horde._status[i] & ELEMENTS
		if now & ~seen.get(horde._uid[i], 0) != 0:
			fresh.append(i)
		seen[horde._uid[i]] = now
	if fresh.is_empty():
		return
	var whole: AttackInfo = AttackInfo.new()
	whole.passes_states = 1.0
	whole.source = source
	var gifts: Array[AttackInfo] = []
	for i: int in fresh:
		var gift: AttackInfo = horde._copied_states(i, whole)
		gift.stun_seconds = 0.0
		gift.terror_seconds = 0.0
		gifts.append(gift)
	for k: int in fresh.size():
		for j: int in members:
			if j != fresh[k]:
				horde._apply_attack_states(j, gifts[k])
	for i: int in members:
		seen[horde._uid[i]] = horde._status[i] & ELEMENTS


func clear() -> void:
	for i: int in _knot.size():
		_knot[i] = null
	knots.clear()
	_due.clear()
