class_name HordeQuills
extends RefCounted
## Gli aculei dell'istrice (GaugeData.Fill.QUILLS): chi ne ha addosso, come si piantano, e le punture ai
## vicini una volta al secondo. Con loro Infilzati (due nemici, uno spiedo) e Attira fulmini. È un pezzo
## dell'orda: i segnali sono i suoi.

## Ogni quanto pungono, e quanto vicino dev'essere chi viene punto.
const STING_EVERY: float = 1.0
const TOUCH: float = 0.2
## Quanti ne servono perché un nemico sia un puntaspilli (l'impresa dell'istrice).
const PINCUSHION: int = 5

class Holder:
	var at: Vector2
	var reach: float = 0.0
	var again: float = 2.0
	var elite_again: float = 3.0
	var per_enemy: int = 5
	var per_elite: int = 10
	## Quanto fa la puntura di ogni aculeo.
	var sting: float = 0.0

var _horde: Horde
## Quanti aculei ha ogni nemico, e di chi sono gli ultimi.
var counts: PackedInt32Array = PackedInt32Array()
var _source: PackedInt32Array = PackedInt32Array()
var _touch_until: PackedFloat32Array = PackedFloat32Array()
var _blow_until: PackedFloat32Array = PackedFloat32Array()
var holders: Dictionary[int, Holder] = {}
var skewerers: Dictionary[int, PassiveData] = {}
var rods: Dictionary[int, PassiveData] = {}
var _lightning: TypeData = load("res://data/types/lightning.tres")
## Infilzati: chi è stato trascinato da un gorgo in questo secondo.
var dragged: Dictionary[int, bool] = {}
var _clock: float = 0.0
var _sting_in: float = STING_EVERY
var _any: bool = false
var _rod_launch: int = 0
var _told: Dictionary[int, int] = {}


func _init(horde: Horde, capacity: int) -> void:
	_horde = horde
	counts.resize(capacity)
	_source.resize(capacity)
	_touch_until.resize(capacity)
	_blow_until.resize(capacity)


func born(i: int) -> void:
	counts[i] = 0
	_touch_until[i] = -INF
	_blow_until[i] = -INF


func copied(i: int, last: int) -> void:
	counts[i] = counts[last]
	_source[i] = _source[last]
	_touch_until[i] = _touch_until[last]
	_blow_until[i] = _blow_until[last]


## L'istrice m è in at: chi lo tocca si porta via un aculeo.
func hold(m: int, at: Vector2, gauge: GaugeData, sting: float) -> void:
	if not holders.has(m):
		holders[m] = Holder.new()
	var holder: Holder = holders[m]
	holder.at = at
	holder.reach = gauge.radius if at.is_finite() else 0.0
	holder.again = gauge.seconds_each
	holder.elite_again = gauge.hold_seconds
	holder.per_enemy = gauge.per_enemy
	holder.per_elite = gauge.per_elite
	holder.sting = sting


func forget(m: int) -> void:
	holders.erase(m)


## Quanti ne può portare il nemico i, piantati da m.
func room(i: int, m: int) -> int:
	var elite: bool = _horde._elite_id[i] >= 0
	var most: int = (holders[m].per_elite if elite else holders[m].per_enemy) if holders.has(m) else (10 if elite else 5)
	return maxi(most - counts[i], 0)


func plant(i: int, m: int, many: int) -> void:
	var more: int = mini(many, room(i, m))
	if more <= 0 or _horde._hp[i] <= 0.0:
		return
	var before: int = counts[i]
	counts[i] += more
	_source[i] = m
	_any = true
	_horde._notes.count(&"QUILLS_PLANTED", m, more)
	if before < PINCUSHION and counts[i] >= PINCUSHION:
		_horde._notes.count(&"PINCUSHIONS", m)


## Il colpo attack ha preso il nemico i: Pins and Needles ne pianta, lo Spillo su un élite resta lì.
func struck(i: int, attack: AttackInfo) -> void:
	if attack.technique != null:
		if attack.technique.plants_quills > 0:
			plant(i, attack.source, attack.technique.plants_quills)
	elif holders.has(attack.source) and _horde._elite_id[i] >= 0 and _clock >= _blow_until[i]:
		_blow_until[i] = _clock + holders[attack.source].elite_again
		plant(i, attack.source, 1)


func advance(sim_delta: float) -> void:
	if holders.is_empty() and not _any:
		return
	_clock += sim_delta
	for m: int in holders:
		var holder: Holder = holders[m]
		if holder.reach > 0.0:
			for i: int in _horde._mixed.around(holder.at, holder.reach):
				if _clock >= _touch_until[i] and _horde._state[i] != Horde.STATE_DOWNED:
					_touch_until[i] = _clock + holder.again
					plant(i, m, 1)
	_sting_in -= sim_delta
	if _sting_in <= 0.0:
		_sting_in += STING_EVERY
		_sting()
		dragged.clear()
	_tell()


# Una volta al secondo: chi è attaccato a chi porta aculei si punge, una volta sola, con quello che ne
# ha di più accanto.
func _sting() -> void:
	var worst: Dictionary[int, int] = {}
	for i: int in _horde._count:
		if counts[i] <= 0 or _horde._hp[i] <= 0.0:
			continue
		for j: int in _horde._mixed.around(_horde._pos[i], _horde._radius[i] + TOUCH):
			if j == i:
				continue
			if not worst.has(j) or counts[worst[j]] < counts[i]:
				worst[j] = i
			if dragged.has(_horde._uid[i]) and not skewerers.is_empty():
				_skewer(i, j)
	if worst.is_empty():
		return
	var spots: PackedVector2Array = PackedVector2Array()
	for j: int in worst:
		var i: int = worst[j]
		var m: int = _source[i]
		var sting: float = holders[m].sting if holders.has(m) else 0.0
		if sting <= 0.0:
			continue
		_horde._set_hitter(m, null)
		_horde._apply_damage(j, sting * counts[i], 0, false, 1.0, false)
		spots.append(_horde._pos[j])
	_horde.quills_stung.emit(spots)


func _tell() -> void:
	var shown: Array[Array] = []
	var held: Dictionary[int, int] = {}
	for m: int in holders:
		held[m] = 0
	_any = false
	var first: int = -1
	for i: int in _horde._count:
		if counts[i] <= 0 or _horde._hp[i] <= 0.0:
			continue
		_any = true
		if first < 0 or counts[i] > counts[first] or counts[i] == counts[first] and _horde._hp[i] > _horde._hp[first]:
			first = i
		if held.has(_source[i]):
			held[_source[i]] += counts[i]
		shown.append([_horde._pos[i], _horde._kind_draw_half[_horde._type[i]] * 2.0, counts[i], _horde._elite_id[i] >= 0, _horde._state[i] == Horde.STATE_DOWNED, i])
	for mark: Array in shown:
		mark[5] = mark[5] == first
	for m: int in held:
		if _told.get(m, -1) != held[m]:
			_told[m] = held[m]
			_horde.quills_told.emit(m, held[m])
	_horde.quills_shown.emit(shown)


# --- Bolt from the Blue, Attira fulmini ----------------------------------------

## Chi ha più aculei addosso (a pari, chi ha più vita). -1 = nessuno ne ha.
func fullest() -> int:
	var best: int = -1
	if not _any:
		return best
	for i: int in _horde._count:
		if counts[i] > 0 and _horde._hp[i] > 0.0 and (best < 0 or counts[i] > counts[best] or counts[i] == counts[best] and _horde._hp[i] > _horde._hp[best]):
			best = i
	return best


## La saetta li ha fatti sparire da chi ha preso.
func harvested(picked: Dictionary[int, bool]) -> void:
	for i: int in picked:
		counts[i] = 0


## Una mossa di Fulmine di un compagno: mezza saetta anche su chi ha più aculei, e se ne va un aculeo.
func attract(attack: AttackInfo) -> void:
	if attack.attack_type != _lightning or not attack.can_react or attack.launch == 0 or attack.launch == _rod_launch or attack.damage <= 0.0:
		return
	for m: int in rods:
		if m == attack.source:
			continue
		var i: int = fullest()
		if i < 0:
			return
		_rod_launch = attack.launch
		counts[i] -= 1
		var bolt: AttackInfo = attack.with_damage(attack.damage * rods[m].multiplier)
		bolt.knockback = 0.0
		bolt.chain_jumps = 0
		_horde.rod_struck.emit(_horde._pos[i], attack)
		_horde._thorn_strike(i, bolt)
		return


# --- Infilzati ----------------------------------------------------------------

## Il nemico i è stato appena spinto: se ha aculei e sbatte contro un altro, restano attaccati.
func pushed(i: int) -> void:
	if counts[i] <= 0 or skewerers.is_empty() or _horde._knock[i] == Vector2.ZERO:
		return
	var j: int = _horde._crowd._behind(i)
	if j < 0:
		return
	var gap: float = maxf(_horde._pos[i].distance_to(_horde._pos[j]) - _horde._radius[i] - _horde._radius[j], 0.0)
	_horde._knock[i] = _horde._knock[i].limit_length(gap)
	_skewer(i, j)


func _skewer(i: int, j: int) -> void:
	var passive: PassiveData = skewerers.values()[0]
	for k: int in [i, j]:
		if _horde._hp[k] > 0.0 and _horde._status[k] & Horde.STATUS_STUN == 0:
			_horde._apply_statuses(k, 0.0, 0.0, passive.seconds)
			_horde._write_look(k)
	_horde.skewered.emit(_horde._pos[i], _horde._pos[j])


func clear() -> void:
	counts.fill(0)
	holders.clear()
	_any = false
