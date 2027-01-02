class_name HordeBell
extends RefCounted
## La campana del ragno palombaro nell'orda (GaugeData.Fill.BELL): dov'è piantata, chi ci sta dentro fermo e bagnato,
## quando si strappa; il retino, In over Your Head e Take the Plunge. Con lei Buon conduttore e Casa sua. È un pezzo
## dell'orda: i segnali sono i suoi.

## Quanto lontano dal domatore si pianta, e dopo quanto si rifà quando non c'è più.
const AWAY: float = 5.0
const AGAIN: float = 1.0
## Quanto in fretta chi è pescato viene tirato dentro, e chi è dentro la segue.
const HAUL: float = 26.0
## Quanto è larga da vuota, rispetto a piena.
const EMPTY_WIDE: float = 0.7
## Per quanto si rinnovano ogni volta fermo, segno e rallentato.
const HOLD: float = 0.25

## Come la tiene il ragno: lo dice la Squadra.
class Tender:
	var most: int = 0
	var wide: float = 0.0
	var seconds: float = 0.0
	var reach: float = 0.0
	var slow: float = 0.0
	var slow_seconds: float = 0.0
	var affinity: float = 1.0
	var element: TypeData
	var conducts: bool = false
	## È fuori dal campo, e la campana resta (Casa sua): il tempo è fermo.
	var away: bool = false

class Bell:
	var at: Vector2 = Vector2.ZERO
	var members: PackedInt32Array = PackedInt32Array()  # i numeri di chi è dentro
	var left: float = 0.0
	var seen: Dictionary[int, int] = {}
	## Si è già riempita, da quando era vuota.
	var brimmed: bool = false

var _horde: Horde
var tenders: Dictionary[int, Tender] = {}
var bells: Dictionary[int, Bell] = {}
var _rest: Dictionary[int, float] = {}
## Per nemico: chi tiene la campana in cui sta (-1 = nessuna).
var inside: PackedInt32Array = PackedInt32Array()
## Le onde che partono dalle campane rotte: [dove, raggio, spinta, mossa, di chi].
var _waves: Array[Array] = []
var _told: bool = false


func _init(horde: Horde, capacity: int) -> void:
	_horde = horde
	inside.resize(capacity)
	inside.fill(-1)


func born(i: int) -> void:
	inside[i] = -1


func copied(i: int, last: int) -> void:
	inside[i] = inside[last]


# --- Dalla Squadra ---------------------------------------------------------------------

func tended(m: int, tender: Tender) -> void:
	tenders[m] = tender


## Il ragno m non la tiene più: si strappa.
func dropped(m: int) -> void:
	tear(m)
	tenders.erase(m)
	_rest.erase(m)


## Quanto è larga adesso la campana di m.
func radius_of(m: int) -> float:
	var tender: Tender = tenders[m]
	return tender.wide * lerpf(EMPTY_WIDE, 1.0, clampf(float(bells[m].members.size()) / maxf(tender.most, 1.0), 0.0, 1.0))


## Si strappa: chi c'era dentro esce rallentato.
func tear(m: int) -> void:
	var bell: Bell = bells.get(m)
	if bell == null:
		return
	bells.erase(m)
	_rest[m] = AGAIN
	for uid: int in bell.members:
		var i: int = _index_of(uid)
		if i >= 0:
			inside[i] = -1
			_horde._apply_statuses(i, tenders[m].slow, tenders[m].slow_seconds, 0.0)


func _index_of(uid: int) -> int:
	var i: int = _horde._uid.find(uid)
	return i if i >= 0 and i < _horde._count and _horde._hp[i] > 0.0 else -1


## Il retino di m: il più vicino al domatore, fra quelli a portata di from.
func net(m: int, from: Vector2, reach: float, blow: AttackInfo, crowd: float) -> void:
	var prey: int = -1
	for elites: bool in [false, true]:
		var best: float = INF
		for i: int in _horde._mixed.around(from, reach):
			if inside[i] >= 0 or (_horde._elite_id[i] >= 0) != elites:
				continue
			var far: float = _horde._pos[i].distance_squared_to(_horde._tamer_pos)
			if far < best:
				best = far
				prey = i
		if prey >= 0:
			break
	if prey < 0:
		return
	var at: Vector2 = _horde._pos[prey]
	var uid: int = _horde._uid[prey]
	var bell: Bell = bells.get(m)
	var full: bool = bell != null and bell.members.size() >= tenders[m].most
	if full:
		blow.damage *= 1.0 + crowd
	blow.single_target = true
	_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, at, at, 0.05, blow)
	prey = _index_of(uid)
	if prey >= 0 and bell != null and not full and _can_enter(prey) and _horde._pin_left[prey] <= 0.0:
		_enter(m, prey)
	_horde.net_thrown.emit(m, at)


func _can_enter(i: int) -> bool:
	return inside[i] < 0 and _horde._hp[i] > 0.0 and _horde._elite_id[i] < 0 and not _horde._is_airborne(i)


func _enter(m: int, i: int) -> void:
	var bell: Bell = bells[m]
	if bell.members.is_empty():
		bell.left = tenders[m].seconds
		bell.seen.clear()
	bell.members.append(_horde._uid[i])
	inside[i] = m
	_horde._notes.count(&"BELLED", m)
	if bell.members.size() == tenders[m].most and not bell.brimmed:
		bell.brimmed = true
		_horde._notes.count(&"BELL_FILLED", m)


## In over Your Head: la campana di m si posa in at, con chi ha dentro, e chiude chi ci sta entro radius.
func moved(m: int, at: Vector2, radius: float) -> void:
	if not tenders.has(m):
		return
	if not bells.has(m):
		bells[m] = Bell.new()
	var bell: Bell = bells[m]
	bell.at = _horde._kept_free(at, 0.5, false)
	bell.left = tenders[m].seconds
	var found: Array[Vector2] = []
	for i: int in _horde._mixed.around(bell.at, maxf(radius, radius_of(m))):
		if _can_enter(i):
			found.append(Vector2(_horde._pos[i].distance_squared_to(bell.at), i))
	found.sort()
	for spot: Vector2 in found:
		if bell.members.size() < tenders[m].most:
			_enter(m, int(spot.y))


## Take the Plunge si è tuffata in at: la campana si rompe, e un'onda spinge via chi le sta attorno.
func plunged(attack: AttackInfo, at: Vector2) -> void:
	var m: int = attack.source
	var bell: Bell = bells.get(m)
	if bell == null or bell.members.is_empty() or bell.at.distance_to(at) > tenders[m].wide:
		return
	_horde._notes.count(&"PLUNGED_AT_ONCE", m, bell.members.size())
	_waves.append([bell.at, attack.technique.bell_wave, attack.technique.bell_push, attack.technique, m])
	tear(m)


# --- Il tempo --------------------------------------------------------------------------

func advance(sim_delta: float) -> void:
	if tenders.is_empty() and not _told:
		return
	if sim_delta > 0.0:
		_send_waves()
		for m: int in _rest.keys():
			_rest[m] -= sim_delta
			if _rest[m] <= 0.0:
				_rest.erase(m)
		for m: int in tenders:
			if bells.has(m):
				_keep(m, sim_delta)
			elif not _rest.has(m) and not tenders[m].away:
				_plant(m)
	var marks: Array[Array] = []
	for m: int in bells:
		var bell: Bell = bells[m]
		marks.append([m, bell.at, radius_of(m), bell.members.size(), tenders[m].most, bell.left / maxf(tenders[m].seconds, 0.01) if not bell.members.is_empty() else 1.0])
	_told = not marks.is_empty()
	_horde.bells_told.emit(marks)


# La pianta dalla parte del domatore dove ci sono più nemici.
func _plant(m: int) -> void:
	var sides: PackedInt32Array = PackedInt32Array()
	sides.resize(8)
	for i: int in _horde._mixed.around(_horde._tamer_pos, tenders[m].reach):
		if inside[i] < 0:
			sides[posmod(roundi((_horde._pos[i] - _horde._tamer_pos).angle() / (TAU / 8.0)), 8)] += 1
	var best: int = 0
	for k: int in 8:
		if sides[k] > sides[best]:
			best = k
	if sides[best] == 0:
		return
	var bell: Bell = Bell.new()
	bell.at = _horde._kept_free(_horde._tamer_pos + Vector2.from_angle(TAU / 8.0 * best) * AWAY, 0.5, false)
	bells[m] = bell


func _keep(m: int, sim_delta: float) -> void:
	var bell: Bell = bells[m]
	var tender: Tender = tenders[m]
	if not tender.away and bell.at.distance_to(_horde._tamer_pos) > tender.reach:
		tear(m)
		return
	if not bell.members.is_empty() and not tender.away:
		bell.left -= sim_delta
		if bell.left <= 0.0:
			tear(m)
			return
	var kept: PackedInt32Array = PackedInt32Array()
	var here: PackedInt32Array = PackedInt32Array()
	for uid: int in bell.members:
		var i: int = _index_of(uid)
		if i < 0:
			continue
		if _horde._is_airborne(i) or _horde._pin_left[i] > 0.0 and _horde._pos[i].distance_to(bell.at) > tender.wide + 0.5:
			# In aria, o inchiodato dove la campana non c'è più.
			inside[i] = -1
			continue
		kept.append(uid)
		here.append(i)
	bell.members = kept
	if kept.is_empty():
		bell.brimmed = false
	var wide: float = radius_of(m)
	var mark: int = _horde._type_index.get(tender.element, 0)
	for k: int in here.size():
		_float(here[k], bell.at + Vector2.from_angle(k * 2.39996) * wide * 0.8 * sqrt((k + 0.5) / maxf(here.size(), 4.0)), mark, tender, sim_delta)
	if tender.conducts and here.size() > 1:
		HordeTies.spread(_horde, here, bell.seen, m)
	for i: int in _horde._mixed.around(bell.at, wide):
		if _horde._elite_id[i] >= 0 and _horde._hp[i] > 0.0:
			_horde._apply_statuses(i, tender.slow, HOLD, 0.0)


# Chi è dentro sta fermo al suo posto, e resta bagnato.
func _float(i: int, seat: Vector2, mark: int, tender: Tender, sim_delta: float) -> void:
	_horde._knock[i] = Vector2.ZERO
	if _horde._pin_left[i] <= 0.0:
		_horde._pos[i] = _horde._kept_free(_horde._pos[i].move_toward(seat, HAUL * sim_delta), _horde._radius[i], _horde._floats(i))
	_horde._stun_left[i] = maxf(_horde._stun_left[i], HOLD)
	if _horde._status[i] & Horde.STATUS_STUN == 0:
		_horde._status[i] |= Horde.STATUS_STUN
		_horde._write_look(i)
	if mark != 0 and _horde._mark[i] != mark:
		_horde._set_mark(i, mark, 1.0, tender.affinity)


func _send_waves() -> void:
	var due: Array[Array] = _waves
	_waves = []
	for wave: Array in due:
		var push: AttackInfo = AttackInfo.new(0.0, (wave[3] as TechniqueData).type, false)
		push.source = wave[4]
		push.leaves_mark = false
		push.knockback = wave[2]
		_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, wave[0], wave[0], wave[1], push)
		_horde.bell_burst.emit(wave[4], wave[0], wave[1])


func clear() -> void:
	for m: int in bells.keys():
		tear(m)
	inside.fill(-1)
	_rest.clear()
	_waves.clear()
