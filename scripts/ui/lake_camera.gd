class_name LakeCamera
extends RefCounted
## La camera del lago delle domande: una ripresa sola, senza stacchi (Davide, 2026-12-27: "sempre un piano
## sequenza"). Da un'inquadratura all'altra ci va girando attorno al domatore, che sta nell'origine; come ci
## va (da che parte, radente all'acqua, sopra la testa, capovolgendosi, con la vertigine) è scritto
## nell'inquadratura dove arriva (LakeShot, "Il viaggio"). Se la si manda altrove a metà strada parte da
## dov'è e con la velocità che ha: non fa mai uno scatto.

## Una vista: da che parte sta attorno al domatore, quanto lontana (logaritmo), quanto in alto, verso dove
## guarda (di lato e in su), quanto è inclinata, quanto stringe (logaritmo). Angoli in radianti.
enum { AROUND, FAR, HIGH, YAW, PITCH, ROLL, LENS, COUNT }

## In quanto tempo si spegne la velocità che aveva quando le si chiede un'altra inquadratura.
const CARRY: float = 0.9
## Non va mai sotto il pelo dell'acqua.
const LOWEST: float = 0.13

var _shot: LakeShot
var _time: float = 0.0
# Quella da cui si parte, finché si aspetta; poi il punto e la velocità da cui si è partiti.
var _old: LakeShot
var _old_time: float = 0.0
var _old_shift: PackedFloat64Array = PackedFloat64Array()
var _wait: float = 0.0
var _aside: float = NAN
var _is_going: bool = false
var _start: PackedFloat64Array = PackedFloat64Array()
var _speed: PackedFloat64Array = PackedFloat64Array()
# I giri interi da aggiungere alle viste di quella dove si va, perché ci si arrivi dalla parte giusta.
var _shift: PackedFloat64Array = PackedFloat64Array()
var _now: PackedFloat64Array = PackedFloat64Array()
var _pace: PackedFloat64Array = PackedFloat64Array()


## Di colpo: solo a schermo buio.
func cut_to(shot: LakeShot) -> void:
	_shot = shot
	_time = 0.0
	_is_going = false
	_old = null
	_shift = _zeros()
	_pace = _zeros()
	_now = _seen(shot, 0.0, _shift)


## Ci va da dov'è, dopo shot.wait secondi.
func go(shot: LakeShot) -> void:
	_old = _shot if not _is_going else null
	_old_time = _time
	_old_shift = _shift
	_start = _now.duplicate()
	_speed = _pace.duplicate()
	_shot = shot
	# Se era già in viaggio non aspetta: tira dritto dove si va adesso.
	_wait = shot.wait if _old != null else 0.0
	_time = 0.0
	_is_going = true
	_aside = NAN
	_find_way()


func is_going() -> bool:
	return _is_going


## Quanti secondi mancano per arrivare.
func left() -> float:
	return maxf(_wait + _shot.travel - _time, 0.0) if _is_going else 0.0


## Quanto è inclinata adesso, in gradi (180 = sottosopra).
func roll() -> float:
	return rad_to_deg(_now[ROLL])


func eye() -> Vector3:
	var far: float = exp(_now[FAR])
	return Vector3(sin(_now[AROUND]) * far, maxf(_now[HIGH], LOWEST), cos(_now[AROUND]) * far)


func basis() -> Basis:
	return Basis.from_euler(Vector3(_now[PITCH], _now[YAW], _now[ROLL]))


func fov() -> float:
	return rad_to_deg(2.0 * atan(exp(_now[LENS])))


func advance(delta: float) -> void:
	if delta <= 0.0:
		return
	_time += delta
	var next: PackedFloat64Array
	if _is_going and _time < _wait:
		next = _seen(_old, _old_time + _time, _old_shift)
		_start = next
		_speed = _pace.duplicate()
	else:
		next = _travel(_time - _wait if _is_going else 0.0)
	for k: int in COUNT:
		_pace[k] = (next[k] - _now[k]) / delta
	_now = next


# --- La strada -------------------------------------------------------------------------------

func _travel(gone: float) -> PackedFloat64Array:
	var goal: PackedFloat64Array = _seen(_shot, _time, _shift)
	if not _is_going:
		return goal
	var share: float = clampf(gone / maxf(_shot.travel, 0.01), 0.0, 1.0)
	if share >= 1.0:
		_is_going = false
		return goal
	var near: float = share * share * share * (share * (share * 6.0 - 15.0) + 10.0)
	var out: PackedFloat64Array = _zeros()
	var carried: float = CARRY * (1.0 - exp(-gone / CARRY))
	for k: int in COUNT:
		out[k] = lerpf(_start[k] + _speed[k] * carried, goal[k], near)
	# A metà strada fa quello che dice l'inquadratura, e lo perde arrivando.
	var middle: float = maxf(near * (1.0 - near) * 4.0, 0.0)
	out[HIGH] += _shot.rise * middle
	out[FAR] += log(_shot.apart) * middle
	out[LENS] += log(_shot.widen) * middle
	out[ROLL] += deg_to_rad(_shot.lean) * middle
	if _shot.watch_share > 0.0:
		# Lo sguardo ci va prima e ci resta di più.
		var held: float = (1.0 - pow(1.0 - middle, 2.0)) * _shot.watch_share
		var far: float = exp(out[FAR])
		var to: Vector3 = _shot.watch - Vector3(sin(out[AROUND]) * far, out[HIGH], cos(out[AROUND]) * far)
		# Di quanto deve girarsi: contato di seguito, se no passando dalla schiena salterebbe dall'altra parte.
		var aside: float = angle_difference(out[YAW], atan2(-to.x, -to.z))
		_aside = aside if is_nan(_aside) else _aside + angle_difference(_aside, aside)
		out[YAW] += _aside * held
		out[PITCH] += (atan2(to.y, Vector2(to.x, to.z).length()) - out[PITCH]) * held
	return out


# Da che parte girare, e lo sguardo dietro: chi gira attorno al domatore continua a vederlo.
func _find_way() -> void:
	_shift = _zeros()
	var goal: PackedFloat64Array = _seen(_shot, 0.0, _shift)
	var turn: float = angle_difference(_start[AROUND], goal[AROUND])
	if _shot.side != 0 and signf(turn) != signf(_shot.side):
		turn += TAU * _shot.side
	_shift[AROUND] = _start[AROUND] + turn - goal[AROUND]
	var look: float = angle_difference(_start[YAW], goal[YAW])
	look += roundf((turn - look) / TAU) * TAU
	_shift[YAW] = _start[YAW] + look - goal[YAW]


# L'inquadratura da ferma: si sposta piano e non si ferma mai del tutto.
static func _seen(shot: LakeShot, time: float, shift: PackedFloat64Array) -> PackedFloat64Array:
	var share: float = 1.0 - exp(-time / shot.seconds)
	var spot: Vector3 = shot.eye_from.lerp(shot.eye_to, share)
	var to: Vector3 = shot.look_from.lerp(shot.look_to, share) - spot
	var out: PackedFloat64Array = _zeros()
	# Gli angoli si contano dal primo istante: scivolando possono passare da mezzo giro, e tornerebbero indietro.
	var first: Vector3 = shot.look_from - shot.eye_from
	var around: float = atan2(shot.eye_from.x, shot.eye_from.z)
	var yaw: float = atan2(-first.x, -first.z)
	out[AROUND] = around + angle_difference(around, atan2(spot.x, spot.z))
	out[FAR] = log(maxf(Vector2(spot.x, spot.z).length(), 0.05))
	out[HIGH] = spot.y
	out[YAW] = yaw + angle_difference(yaw, atan2(-to.x, -to.z))
	out[PITCH] = atan2(to.y, Vector2(to.x, to.z).length())
	out[ROLL] = deg_to_rad(shot.roll)
	out[LENS] = log(tan(deg_to_rad(lerpf(shot.fov_from, shot.fov_to, share)) * 0.5))
	for k: int in COUNT:
		out[k] += shift[k]
	return out


static func _zeros() -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	out.resize(COUNT)
	return out
