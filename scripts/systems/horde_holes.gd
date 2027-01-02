class_name HordeHoles
extends RefCounted
## La vespa nell'orda (GaugeData.Fill.HOLES): le punture, i fori, le mosse dei compagni che ci entrano ed escono
## dall'altra parte, e chi è menato per il naso (Lead by the Nose). Con lei Sottopelle, Ago lasciato e A catena.
## È un pezzo dell'orda: i segnali sono i suoi.

## Quanto in fretta gli altri fanno posto a chi è menato per il naso.
const ROOM_SPEED: float = 5.0
## Di quanto può allontanarsi chi sta pungendo prima che ne scelga un altro.
const KEEP_MORE: float = 2.0

## Come punge la vespa: lo dice la Squadra.
class Needle:
	## Le punture che servono, e le mosse che regge un foro: per un nemico comune e per un élite.
	var needs: int = 3
	var elite_needs: int = 6
	var uses: int = 1
	var elite_uses: int = 3
	## Quanto lontano esce il colpo, quanto è largo per parte, e che parte del danno tiene.
	var reach: float = 0.0
	var radius: float = 0.0
	var share: float = 0.0
	## Chi sta pungendo (numero del nemico, 0 = nessuno).
	var prey: int = 0

var _horde: Horde
var needles: Dictionary[int, Needle] = {}
## Per nemico: le punture, di chi, quante mosse regge ancora il foro (0 = non è forato), e l'ultimo lancio passato.
var pricks: PackedByteArray = PackedByteArray()
var uses: PackedByteArray = PackedByteArray()
var _owner: PackedInt32Array = PackedInt32Array()
var _passed: PackedInt32Array = PackedInt32Array()
## Ago lasciato: vespa -> il nemico il cui foro non si chiude finché lei è fuori.
var _kept: Dictionary[int, int] = {}
## Le passive accese: Sottopelle e A catena.
var sealers: Dictionary[int, PassiveData] = {}
var chainers: Dictionary[int, PassiveData] = {}
## I colpi che stanno per uscire: [da, a, larghezza, colpo].
var _exits: Array[Array] = []
## Chi è menato per il naso: numero del nemico -> quanto spazio vuole.
var _led: Dictionary[int, float] = {}
var _counted: Dictionary[int, int] = {}
var _told: bool = false


func _init(horde: Horde, capacity: int) -> void:
	_horde = horde
	pricks.resize(capacity)
	uses.resize(capacity)
	_owner.resize(capacity)
	_passed.resize(capacity)


func born(i: int) -> void:
	pricks[i] = 0
	uses[i] = 0
	_owner[i] = -1
	_passed[i] = 0


func copied(i: int, last: int) -> void:
	pricks[i] = pricks[last]
	uses[i] = uses[last]
	_owner[i] = _owner[last]
	_passed[i] = _passed[last]


# --- Dalla Squadra --------------------------------------------------------------

func taught(m: int, needle: Needle) -> void:
	if needles.has(m):
		needle.prey = needles[m].prey
	needles[m] = needle


## La vespa m non c'è più: i suoi fori si chiudono.
func forget(m: int) -> void:
	if not needles.erase(m):
		return
	_kept.erase(m)
	_counted.erase(m)
	for i: int in _horde._count:
		if _owner[i] == m:
			_close(i)


## La vespa m esce dal campo; con Ago lasciato (stays) chi stava pungendo resta forato, e il foro non si chiude.
func went_out(m: int, stays: bool) -> void:
	var i: int = _index_of(needles[m].prey) if needles.has(m) and stays else -1
	if i >= 0:
		_open(i, m)
		_kept[m] = _horde._uid[i]


func came_back(m: int) -> void:
	_kept.erase(m)


## Chi punge la vespa m da from: sempre lo stesso finché è in piedi e a portata, se no il più grosso.
func aim(m: int, from: Vector2, reach: float) -> void:
	var needle: Needle = needles.get(m)
	if needle == null:
		return
	var i: int = _index_of(needle.prey)
	if i < 0 or _horde._pos[i].distance_to(from) > reach + KEEP_MORE:
		i = _horde._chase._biggest(from, reach)
		needle.prey = _horde._uid[i] if i >= 0 else 0
	if i >= 0:
		_horde.stab_aimed.emit(m, _horde._pos[i])


func _index_of(uid: int) -> int:
	var i: int = _horde._uid.find(uid) if uid != 0 else -1
	return i if i >= 0 and i < _horde._count and _horde._hp[i] > 0.0 else -1


# --- I colpi --------------------------------------------------------------------

## Se il nemico i è forato.
func is_open(i: int) -> bool:
	return uses[i] > 0


## Quante volte vale il colpo attack sul nemico i (Straight to the Point su chi è già forato). Un élite già forato la
## fa tornare indietro.
func worth(i: int, attack: AttackInfo) -> float:
	if attack.technique == null or uses[i] == 0 or attack.through != null:
		return 1.0
	if attack.technique.holed_returns and attack.can_react and _horde._elite_id[i] >= 0:
		_horde.hole_retraced.emit(attack.source)
	return attack.technique.holed_damage


## Il colpo attack ha appena ferito il nemico i, che può essere caduto: se è forato la mossa di un compagno ci entra.
func pierced(i: int, attack: AttackInfo) -> void:
	if attack.through != null:
		_horde._notes.count(&"THROUGH_HOLES", attack.through.owner)
		return
	if uses[i] == 0 or attack.technique == null or not attack.can_react or attack.source < 0 or attack.source == _owner[i] or attack.launch != 0 and _passed[i] == attack.launch:
		return
	var needle: Needle = needles.get(_owner[i])
	if needle == null:
		return
	_passed[i] = attack.launch
	var from: Vector2 = _horde._riders.from_of(attack.technique)
	var way: Vector2 = from.direction_to(_horde._pos[i]) if from.is_finite() else _horde._tamer_pos.direction_to(_horde._pos[i])
	if way == Vector2.ZERO:
		way = Vector2.RIGHT
	var blow: AttackInfo = attack.with_damage(attack.damage * needle.share)
	blow.single_target = false
	blow.second_target = 0.0
	blow.most_struck = 0
	blow.chain_jumps = 0
	blow.state_once = 0
	blow.pool = 0
	blow.gathers = false
	blow.knockback_sideways = false
	blow.knockback_inward = false
	blow.knockback_to_axis = false
	blow.tugs_to = Vector2.INF
	blow.tip_multiplier = 1.0
	blow.center_bonus = 0.0
	blow.weakest_target = false
	blow.skips = _horde._uid[i]
	blow.through = AttackInfo.Through.new()
	blow.through.owner = _owner[i]
	blow.through.opens = _horde._riders.openings(attack.technique, chainers[_owner[i]].count) if chainers.has(_owner[i]) else null
	_exits.append([_horde._pos[i], _horde._pos[i] + way * (needle.reach + _horde._radius[i]), needle.radius * 2.0, blow])
	if _kept.get(_owner[i], 0) != _horde._uid[i]:
		uses[i] -= 1
		if uses[i] == 0:
			_close(i)


## Il colpo attack ha preso il nemico i, che è vivo; was_open = era già forato prima.
func struck(i: int, attack: AttackInfo, was_open: bool) -> void:
	if attack.through != null:
		if attack.through.opens != null and attack.through.opens.left > 0 and uses[i] == 0:
			attack.through.opens.left -= 1
			_open(i, attack.through.owner)
		return
	if attack.pricks > 0:
		_prick(i, attack.source, attack.pricks)
	var move: TechniqueData = attack.technique
	if move == null or not needles.has(attack.source):
		return
	if was_open and move.holed_damage != 1.0:
		_horde._topple(i)
	if move.opens_holes:
		_open(i, attack.source)
	if move.lead_seconds > 0.0 and attack.can_react:
		_lead(i, attack.source, move)


func _prick(i: int, m: int, count: int) -> void:
	var needle: Needle = needles.get(m)
	if needle == null:
		return
	if uses[i] > 0:
		return
	_owner[i] = m
	pricks[i] = mini(pricks[i] + count, 255)
	if pricks[i] >= (needle.elite_needs if _horde._elite_id[i] >= 0 else needle.needs):
		_open(i, m)


func _open(i: int, m: int) -> void:
	var needle: Needle = needles.get(m)
	if needle == null:
		return
	if uses[i] == 0:
		_horde._notes.count(&"HOLED", m)
	_owner[i] = m
	pricks[i] = 0
	uses[i] = maxi(uses[i], needle.elite_uses if _horde._elite_id[i] >= 0 else needle.uses)


func _close(i: int) -> void:
	uses[i] = 0
	pricks[i] = 0
	_owner[i] = -1


func died(i: int) -> void:
	if uses[i] > 0 and _horde._elite_id[i] >= 0:
		_horde._notes.count(&"HOLED_ELITES", _owner[i])


# --- Menare per il naso ---------------------------------------------------------

func _lead(i: int, m: int, move: TechniqueData) -> void:
	if _horde._elite_id[i] >= 0:
		_horde._apply_statuses(i, 0.0, 0.0, move.lead_elite * move.affinity_time, true)
		return
	var to: Vector2 = move.lead_to if move.lead_to.is_finite() else _horde._pos[i]
	_horde._wiles.lead(i, m, move.lead_seconds * move.affinity_time, to)
	_led[_horde._uid[i]] = move.lead_room


# Gli altri fanno posto a chi passa.
func _make_room(sim_delta: float) -> void:
	for uid: int in _led.keys():
		var i: int = _index_of(uid)
		if i < 0 or _horde._wiles.ways[i] != HordeWiles.Way.LED:
			_led.erase(uid)
			continue
		var at: Vector2 = _horde._pos[i]
		for j: int in _horde._mixed.around(at, _led[uid]):
			if j == i or _horde._elite_id[j] >= 0 or _horde._pin_left[j] > 0.0 or _horde._is_airborne(j) or _horde._state[j] == Horde.STATE_DOWNED:
				continue
			var off: Vector2 = _horde._pos[j] - at
			var away: Vector2 = off.normalized() if off.length_squared() > 0.0001 else Vector2.from_angle(_horde._uid[j] * 0.7)
			_horde._pos[j] = _horde._kept_free(_horde._pos[j] + away * ROOM_SPEED * sim_delta, _horde._radius[j], _horde._floats(j))


# --- Il tempo -------------------------------------------------------------------

func advance(sim_delta: float) -> void:
	if needles.is_empty() and not _told:
		return
	if not _exits.is_empty() and sim_delta > 0.0:
		var outs: Array[Array] = _exits
		_exits = []
		for out: Array in outs:
			_horde.on_area_damage_requested(TechniqueData.Shape.LINE, out[0], out[1], out[2], out[3])
			_horde.hole_crossed.emit(out[0], out[1], out[2], out[3])
	if not _led.is_empty() and sim_delta > 0.0:
		_make_room(sim_delta)
	var counts: Dictionary[int, int] = {}
	var marks: Array[Array] = []
	for i: int in _horde._count:
		if _horde._hp[i] <= 0.0 or uses[i] == 0 and pricks[i] == 0:
			continue
		var m: int = _owner[i]
		var needle: Needle = needles.get(m)
		if needle == null:
			continue
		var open: bool = uses[i] > 0
		if open:
			counts[m] = counts.get(m, 0) + 1
			if sealers.has(m) and sim_delta > 0.0:
				_seal(i, sim_delta)
		marks.append([_horde._pos[i], _horde._kind_draw_half[_horde._type[i]] * 2.0, 1.0 if open else float(pricks[i]) / (needle.elite_needs if _horde._elite_id[i] >= 0 else needle.needs), m, uses[i], _horde._wiles.ways[i] == HordeWiles.Way.LED, _horde._aim_active and _horde.aim_covers(i), needle.reach])
	for m: int in needles:
		if _counted.get(m, -1) != counts.get(m, 0):
			_counted[m] = counts.get(m, 0)
			_horde.holes_counted.emit(m, _counted[m])
	_told = not marks.is_empty()
	_horde.holes_told.emit(marks)


# Sottopelle: gli stati di chi è forato non passano.
func _seal(i: int, sim_delta: float) -> void:
	for bit: int in Horde.ELEMENT_BITS:
		if _horde._status[i] & bit != 0:
			_horde._set_state_left(i, bit, _horde._state_left(i, bit) + sim_delta)


func clear() -> void:
	for i: int in uses.size():
		_close(i)
	for m: int in needles:
		needles[m].prey = 0
	_exits.clear()
	_led.clear()
	_kept.clear()
