class_name HordeFruits
extends RefCounted
## Quello che i colpi dei frutti fanno ai nemici, oltre al danno e agli stati degli elementi: li
## fermano (non troppo spesso) e li spingono. È un pezzo dell'orda: i segnali sono i suoi.

const CONFIG: FruitConfig = preload("res://data/config/fruits.tres")

var _horde: Horde
## Per nemico: quando un frutto l'ha fermato e l'ha spinto l'ultima volta, e quante volte l'ha fermato.
var _held_at: PackedFloat32Array = PackedFloat32Array()
var _shoved_at: PackedFloat32Array = PackedFloat32Array()
var _times_held: PackedInt32Array = PackedInt32Array()


func _init(horde: Horde, capacity: int) -> void:
	_horde = horde
	_held_at.resize(capacity)
	_shoved_at.resize(capacity)
	_times_held.resize(capacity)


## Un nemico nuovo al posto i.
func born(i: int) -> void:
	_held_at[i] = -INF
	_shoved_at[i] = -INF
	_times_held[i] = 0


## L'ultimo nemico prende il posto di uno che non c'è più.
func copied(i: int, last: int) -> void:
	_held_at[i] = _held_at[last]
	_shoved_at[i] = _shoved_at[last]
	_times_held[i] = _times_held[last]


## Il colpo di un frutto ha preso il nemico i, che è ancora vivo.
func touched(i: int, attack: AttackInfo) -> void:
	if not attack.grips.is_empty() and may_hold(i):
		_hold(i, attack.grips[_times_held[i] % attack.grips.size()])
	var trace: AttackInfo.Trace = attack.trace
	if trace != null and trace.shove > 0.0:
		var away: Vector2 = _horde._pos[i] - _horde._m34_origin
		_shove(i, away.normalized() if trace.outward and away.length_squared() > 0.0001 else Vector2.from_angle(trace.heading), trace.shove)


## Falso nei secondi dopo l'ultima volta che un frutto l'ha fermato.
func may_hold(i: int) -> bool:
	return _horde._anim_time - _held_at[i] >= CONFIG.hold_rest


func _hold(i: int, grip: AttackInfo) -> void:
	_held_at[i] = _horde._anim_time
	_times_held[i] += 1
	_horde._apply_attack_states(i, grip)
	if grip.pin_seconds > 0.0:
		_horde._pin_left[i] = maxf(_horde._pin_left[i], grip.pin_seconds * _horde._effect_share(i))
		_horde._knock[i] = Vector2.ZERO


func _shove(i: int, way: Vector2, far: float) -> void:
	if _horde._pin_left[i] > 0.0 or _horde._anim_time - _shoved_at[i] < CONFIG.shove_rest:
		return
	_shoved_at[i] = _horde._anim_time
	_horde._knock[i] = way * far * _horde._knock_taken(i)
