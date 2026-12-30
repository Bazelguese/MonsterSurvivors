class_name HordeCalm
extends RefCounted
## La rana che medita nell'orda: il ciclone di Eye of the Storm, che trascina in tondo; la Ninna nanna, che
## addormenta chi è lento e le resta vicino; e l'Acqua cheta, che tiene il segno d'Acqua dopo una reazione.
## È un pezzo dell'orda: i segnali sono i suoi.

## Quanto dentro l'anello restano, dal bordo e dal centro, e in quanto ci finisce chi era in mezzo.
const EDGE: float = 0.35
const OUT_SPEED: float = 9.0

class Frog:
	var at: Vector2
	var points: int = 0
	var full: bool = false
	var burst: int = 0

var _horde: Horde
var _frogs: Dictionary[int, Frog] = {}
var lullers: Dictionary[int, PassiveData] = {}
var stills: Dictionary[int, PassiveData] = {}
## Da quanto è lento vicino a lei, se dorme, e se ha già dormito.
var _drowsy: PackedFloat32Array = PackedFloat32Array()
var asleep: PackedByteArray = PackedByteArray()
var _slept: PackedByteArray = PackedByteArray()
## Acqua cheta: in quale raffica il segno di ognuno è già rimasto.
var _kept: PackedInt32Array = PackedInt32Array()
var _water: TypeData = load("res://data/types/water.tres")
var _any: bool = false


func _init(horde: Horde, capacity: int) -> void:
	_horde = horde
	_drowsy.resize(capacity)
	asleep.resize(capacity)
	_slept.resize(capacity)
	_kept.resize(capacity)


func born(i: int) -> void:
	_drowsy[i] = 0.0
	asleep[i] = 0
	_slept[i] = 0
	_kept[i] = -1


func copied(i: int, last: int) -> void:
	_drowsy[i] = _drowsy[last]
	asleep[i] = asleep[last]
	_slept[i] = _slept[last]
	_kept[i] = _kept[last]


## La rana m è in at con tanti punti di calma; burst = quale raffica è questa.
func told(m: int, at: Vector2, points: int, full: bool, burst: int) -> void:
	if not _frogs.has(m):
		_frogs[m] = Frog.new()
	var frog: Frog = _frogs[m]
	frog.at = at
	frog.points = points
	frog.full = full
	frog.burst = burst


func forget(m: int) -> void:
	_frogs.erase(m)


# --- Il ciclone ---------------------------------------------------------------

## L'anello attorno a center gira per sim_delta secondi: porta con sé i nemici comuni, gli élite no. Chi era
## nel mezzo finisce nell'anello.
func whirl(move: TechniqueData, center: Vector2, inner: float, outer: float, sim_delta: float) -> void:
	for i: int in _horde._mixed.around(center, outer):
		if _horde._elite_id[i] >= 0 or _horde._pin_left[i] > 0.0 or _horde._is_airborne(i):
			continue
		var rel: Vector2 = _horde._pos[i] - center
		var gap: float = rel.length()
		if gap > outer:
			continue
		var way: Vector2 = rel / gap if gap > 0.01 else Vector2.from_angle(float(_horde._uid[i] % 63) * 0.1)
		var least: float = inner + EDGE
		var ring: float = clampf(gap, minf(least, gap + OUT_SPEED * sim_delta), maxf(outer - EDGE, least))
		way = way.rotated(move.whirl_speed * sim_delta / maxf(ring, 0.5))
		_horde._knock[i] = Vector2.ZERO
		if _horde._cocoons.is_wrapped(i):
			_horde._cocoons.turned[i] += move.whirl_speed * sim_delta * 2.2
		_horde._pos[i] = _horde._kept_free(center + way * ring, _horde._radius[i], _horde._floats(i))
		_horde._vel[i] = way.orthogonal() * -move.whirl_speed
		if _horde._locks != null:
			_horde._locks.moved(i, move, _horde._status[i])
		if not _horde._quills.skewerers.is_empty():
			_horde._quills.pushed(i)


# --- Ninna nanna --------------------------------------------------------------

var _seen: bool = false


func advance(sim_delta: float) -> void:
	if _any or _seen:
		var marks: Array[Array] = sleepers()
		_seen = not marks.is_empty()
		_horde.sleepers_told.emit(marks)
	if lullers.is_empty() and not _any or sim_delta <= 0.0:
		return
	if _any:
		_any = false
		for i: int in _horde._count:
			if asleep[i] == 1:
				if _horde._hp[i] <= 0.0 or _horde._status[i] & Horde.STATUS_STUN == 0:
					asleep[i] = 0
				else:
					_any = true
	for m: int in lullers:
		var frog: Frog = _frogs.get(m)
		var passive: PassiveData = lullers[m]
		if frog == null or frog.points < passive.count:
			continue
		for i: int in _horde._mixed.around(frog.at, passive.radius):
			if _slept[i] == 1 or asleep[i] == 1:
				continue
			if _horde._status[i] & Horde.STATUS_SLOW == 0 or _horde._state[i] == Horde.STATE_DOWNED:
				_drowsy[i] = 0.0
				continue
			_drowsy[i] += sim_delta
			if _drowsy[i] >= passive.interval:
				_slept[i] = 1
				asleep[i] = 1
				_any = true
				_horde._apply_statuses(i, 0.0, 0.0, passive.seconds)
				_horde._write_look(i)


## Il colpo attack prende il nemico i: se dormiva si sveglia. Il Tonfo di chi l'ha addormentato no.
func struck(i: int, attack: AttackInfo) -> void:
	if attack.technique == null and lullers.has(attack.source):
		return
	asleep[i] = 0
	_horde._stun_left[i] = minf(_horde._stun_left[i], 0.001)


## Chi dorme adesso, per i segni: [dove, quanto è alto].
func sleepers() -> Array[Array]:
	var out: Array[Array] = []
	if _any:
		for i: int in _horde._count:
			if asleep[i] == 1 and _horde._hp[i] > 0.0:
				out.append([_horde._pos[i], _horde._kind_draw_half[_horde._type[i]] * 2.0])
	return out


# --- Acqua cheta --------------------------------------------------------------

## Il segno del nemico i sta per essere consumato da una reazione: vero se resta, una volta a raffica.
func keeps_mark(i: int) -> bool:
	if _horde._mark[i] != _horde._type_index.get(_water, 0):
		return false
	for m: int in stills:
		var frog: Frog = _frogs.get(m)
		if frog != null and frog.full and _kept[i] != frog.burst:
			_kept[i] = frog.burst
			return true
	return false


func clear() -> void:
	_frogs.clear()
	asleep.fill(0)
	_slept.fill(0)
	_drowsy.fill(0.0)
	_any = false
