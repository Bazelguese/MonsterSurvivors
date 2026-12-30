class_name HordeCocoons
extends RefCounted
## I bozzoli del bruco di ferro (GaugeData.Fill.COCOONS): i fili che si attaccano, chi resta chiuso, chi
## rotola, e le farfalle di Cutting Edge. Con loro Inciampo e A doppio filo. È un pezzo dell'orda: i segnali
## sono i suoi.

## Quanto vicino a un bozzolo si inciampa.
const TOUCH: float = 0.12
## Le farfalle: quanto volano svelte, fin dove cercano, ogni quanto tagliano, e quante insieme al più.
const WING_SPEED: float = 6.0
const WING_REACH: float = 9.0
const CUT_EVERY: float = 0.8
const CUT_NEAR: float = 0.7
const WINGS_MOST: int = 48
const NOT_COPIED: int = Horde.STATUS_STUN | Horde.STATUS_WEAKENED

class Wing:
	var at: Vector2
	var left: float = 0.0
	var cut_in: float = 0.4
	var attack: AttackInfo
	var prey: int = 0
	var seed: float = 0.0

var _horde: Horde
## Quanti fili ha addosso ognuno, e fra quanto si staccano; per quanto è ancora chiuso, e da chi.
var threads: PackedByteArray = PackedByteArray()
var _thread_left: PackedFloat32Array = PackedFloat32Array()
var left: PackedFloat32Array = PackedFloat32Array()
var _owner: PackedInt32Array = PackedInt32Array()
var _roll: PackedFloat32Array = PackedFloat32Array()
## Quanto ha rotolato, per il disegno; chi ha già inciampato; gli stati già passati ai vicini.
var turned: PackedFloat32Array = PackedFloat32Array()
var _stumbled: PackedByteArray = PackedByteArray()
var _lent: PackedInt32Array = PackedInt32Array()
var stumblers: Dictionary[int, PassiveData] = {}
var doublers: Dictionary[int, PassiveData] = {}
var wings: Array[Wing] = []
## Quanti ne ha chiusi ogni bruco.
var counts: Dictionary[int, int] = {}
var _any: bool = false
var _water: TypeData = load("res://data/types/water.tres")
var _nature: TypeData = load("res://data/types/nature.tres")


func _init(horde: Horde, capacity: int) -> void:
	_horde = horde
	threads.resize(capacity)
	_thread_left.resize(capacity)
	left.resize(capacity)
	_owner.resize(capacity)
	_roll.resize(capacity)
	turned.resize(capacity)
	_stumbled.resize(capacity)
	_lent.resize(capacity)


func born(i: int) -> void:
	threads[i] = 0
	left[i] = 0.0
	turned[i] = 0.0
	_stumbled[i] = 0
	_lent[i] = 0


func copied(i: int, last: int) -> void:
	threads[i] = threads[last]
	_thread_left[i] = _thread_left[last]
	left[i] = left[last]
	_owner[i] = _owner[last]
	_roll[i] = _roll[last]
	turned[i] = turned[last]
	_stumbled[i] = _stumbled[last]
	_lent[i] = _lent[last]


func is_wrapped(i: int) -> bool:
	return left[i] > 0.0


# --- I fili e i bozzoli -------------------------------------------------------

## Il colpo attack, che porta seta, ha preso il nemico i, che è vivo.
func silked(i: int, attack: AttackInfo) -> void:
	var gauge: GaugeData = attack.silk
	if attack.technique != null and attack.technique.wraps:
		_close(i, attack, &"WRAPPED")
		return
	if left[i] > 0.0:
		return
	_any = true
	threads[i] += 1
	_thread_left[i] = gauge.thread_seconds
	if threads[i] >= attack.silk_needs:
		_close(i, attack, &"COCOONS_SPUN")


func _close(i: int, attack: AttackInfo, deed: StringName) -> void:
	var gauge: GaugeData = attack.silk
	threads[i] = 0
	_any = true
	if _horde._elite_id[i] >= 0:
		# La seta rallenta gli élite, e basta.
		_horde._apply_statuses(i, _water.state_amount, gauge.elite_seconds, 0.0, true)
		return
	if left[i] <= 0.0:
		if counts.get(attack.source, 0) >= gauge.maximum_at(0):
			return
		counts[attack.source] = counts.get(attack.source, 0) + 1
		_lent[i] = _horde._status[i]
		_horde._notes.count(deed, attack.source)
	left[i] = gauge.hold_seconds
	_owner[i] = attack.source
	_roll[i] = gauge.roll
	var shut: AttackInfo = AttackInfo.new(0.0, null, false)
	shut.source = attack.source
	shut.leaves_mark = false
	shut.stun_seconds = gauge.hold_seconds
	shut.weaken_fraction = _nature.state_amount
	shut.weaken_seconds = gauge.hold_seconds
	_horde._apply_attack_states(i, shut)


# Il bozzolo del nemico i si apre.
func _open(i: int) -> void:
	if left[i] <= 0.0:
		return
	left[i] = 0.0
	turned[i] = 0.0
	counts[_owner[i]] = maxi(counts.get(_owner[i], 0) - 1, 0)
	_horde._stun_left[i] = minf(_horde._stun_left[i], 0.001)


## Quanto più lontano va chi viene spinto.
func rolls(i: int) -> float:
	return _roll[i] if left[i] > 0.0 else 1.0


## Il colpo attack ha preso il nemico i, che ha già gli stati nuovi: Cutting Edge apre il bozzolo, e con A
## doppio filo quello che è successo a lui succede ai bozzoli accanto, una volta per stato.
func struck(i: int, attack: AttackInfo) -> void:
	if left[i] <= 0.0:
		return
	if attack.technique != null and attack.technique.butterfly_seconds > 0.0:
		_open(i)
		return
	var fresh: int = _horde._status[i] & ~_lent[i] & ~NOT_COPIED
	if doublers.is_empty() or fresh == 0:
		return
	_lent[i] |= fresh
	var whole: AttackInfo = AttackInfo.new()
	whole.passes_states = 1.0
	whole.source = attack.source
	var same: AttackInfo = _horde._copied_states(i, whole)
	same.stun_seconds = 0.0
	same.weaken_seconds = 0.0
	var reach: float = doublers.values()[0].radius
	for j: int in _horde._mixed.around(_horde._pos[i], reach):
		if j != i and left[j] > 0.0 and _horde._hp[j] > 0.0:
			_lent[j] |= fresh
			_horde._apply_attack_states(j, same)
			_horde.state_passed.emit(_horde._pos[i], _horde._pos[j], same.attack_type.color if same.attack_type != null else Color.WHITE)


## Il nemico i cade: se era chiuso e l'ha aperto Cutting Edge, ne esce una farfalla.
func died(i: int) -> void:
	threads[i] = 0
	if left[i] <= 0.0:
		return
	var move: TechniqueData = _horde._hit_technique
	var cut: bool = move != null and move.butterfly_seconds > 0.0
	var source: int = _horde._hit_source
	left[i] = 0.0
	counts[_owner[i]] = maxi(counts.get(_owner[i], 0) - 1, 0)
	if not cut or wings.size() >= WINGS_MOST:
		return
	var wing: Wing = Wing.new()
	wing.at = _horde._pos[i]
	wing.left = move.butterfly_seconds
	wing.seed = float(_horde._uid[i] % 97)
	wing.cut_in = 0.3 + fmod(wing.seed * 0.137, 0.4)
	var power: float = _blow.damage if _blow != null else move.damage
	wing.attack = AttackInfo.new(power * move.butterfly_share, move.type, false)
	wing.attack.source = source
	wing.attack.leaves_mark = false
	wing.attack.single_target = true
	wings.append(wing)
	_horde._notes.count(&"BUTTERFLIES", source)


## Il colpo di Cutting Edge che sta aprendo i bozzoli: le farfalle prendono da lì la loro forza.
var _blow: AttackInfo


func cutting(attack: AttackInfo) -> void:
	_blow = attack if attack.technique != null and attack.technique.butterfly_seconds > 0.0 and attack.picks != null else null


# --- Il tempo -----------------------------------------------------------------

func advance(sim_delta: float) -> void:
	if not _any and wings.is_empty():
		return
	_fly(sim_delta)
	var marks: Array[Array] = []
	if _any:
		_any = false
		for i: int in _horde._count:
			if _horde._hp[i] <= 0.0:
				continue
			if threads[i] > 0:
				_thread_left[i] -= sim_delta
				if _thread_left[i] <= 0.0:
					threads[i] = 0
				else:
					_any = true
					marks.append([_horde._pos[i], _horde._kind_draw_half[_horde._type[i]] * 2.0, threads[i], 0.0])
			if left[i] <= 0.0:
				continue
			left[i] -= sim_delta
			if left[i] <= 0.0:
				left[i] = 0.001
				_open(i)
				continue
			_any = true
			# Niente lo sveglia prima: la seta lo tiene.
			_horde._stun_left[i] = maxf(_horde._stun_left[i], left[i])
			if _horde._status[i] & Horde.STATUS_STUN == 0:
				_horde._status[i] |= Horde.STATUS_STUN
				_horde._write_look(i)
			var speed: Vector2 = _horde._knock[i]
			if speed != Vector2.ZERO:
				turned[i] += signf(speed.x if absf(speed.x) > 0.001 else 1.0) * minf(speed.length(), Horde.KNOCKBACK_SPEED * sim_delta) * 2.2
			marks.append([_horde._pos[i], _horde._kind_draw_half[_horde._type[i]] * 2.0, -1, turned[i]])
			if not stumblers.is_empty():
				_trip_over(i)
	_horde.cocoons_told.emit(marks, wings)
	for m: int in counts:
		_horde.cocoons_counted.emit(m, counts[m])


# Inciampo: chi tocca il bozzolo i resta sbilanciato, una volta sola.
func _trip_over(i: int) -> void:
	for j: int in _horde._mixed.around(_horde._pos[i], _horde._radius[i] + TOUCH):
		if j == i or left[j] > 0.0 or _stumbled[j] == 1 or _horde._state[j] == Horde.STATE_DOWNED or _horde._is_airborne(j):
			continue
		_stumbled[j] = 1
		var trip: AttackInfo = AttackInfo.new(0.0, null, false)
		trip.leaves_mark = false
		trip.source = stumblers.keys()[0]
		trip.unbalance_seconds = stumblers.values()[0].seconds
		trip.unbalance_falls = 1
		_horde._set_hitter(trip.source, null)
		_horde._apply_attack_states(j, trip)


# Le farfalle vanno sul nemico più vicino e lo tagliano; ognuna per conto suo.
func _fly(sim_delta: float) -> void:
	for k: int in range(wings.size() - 1, -1, -1):
		var wing: Wing = wings[k]
		wing.left -= sim_delta
		if wing.left <= 0.0:
			wings.remove_at(k)
			continue
		wing.cut_in -= sim_delta
		var i: int = _horde._uid.find(wing.prey) if wing.prey != 0 else -1
		if i < 0 or i >= _horde._count or _horde._hp[i] <= 0.0 or wing.cut_in <= 0.0 and _horde._pos[i].distance_to(wing.at) > CUT_NEAR + _horde._radius[i]:
			i = _nearest(wing)
			wing.prey = _horde._uid[i] if i >= 0 else 0
		if i < 0:
			continue
		wing.at = wing.at.move_toward(_horde._pos[i], WING_SPEED * sim_delta)
		if wing.cut_in <= 0.0 and _horde._pos[i].distance_to(wing.at) <= CUT_NEAR + _horde._radius[i]:
			wing.cut_in = CUT_EVERY
			wing.prey = 0
			_horde.on_area_damage_requested(TechniqueData.Shape.CIRCLE, _horde._pos[i], _horde._pos[i], 0.05, wing.attack)


# Non tutte sullo stesso: ognuna salta qualche nemico, secondo il suo numero.
func _nearest(wing: Wing) -> int:
	var near: PackedInt32Array = _horde._mixed.around(wing.at, WING_REACH)
	var best: int = -1
	var least: float = INF
	for i: int in near:
		if _horde._hp[i] <= 0.0:
			continue
		var gap: float = _horde._pos[i].distance_to(wing.at) + fmod(float(_horde._uid[i]) * 0.618 + wing.seed * 0.37, 1.0) * 1.5
		if gap < least:
			least = gap
			best = i
	return best


## Chi è chiuso adesso.
func wrapped() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for i: int in _horde._count:
		if left[i] > 0.0 and _horde._hp[i] > 0.0:
			out.append(i)
	return out


func clear() -> void:
	left.fill(0.0)
	threads.fill(0)
	_stumbled.fill(0)
	wings.clear()
	for m: int in counts:
		counts[m] = 0
	_any = true
