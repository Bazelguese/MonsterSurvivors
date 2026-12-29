class_name PadroneSteps
extends RefCounted
## I passi del Padrone mentre si sposta dentro un colpo: ogni piede che tocca terra resta dov'è, e si sposta solo
## facendo un passo. Il movimento sotto non lo sa: qui gambe (e, a quattro zampe, braccia) si piegano finché ogni
## piede sta al suo posto, e il bacino scende se le gambe non ci arrivano.
## Un pezzo di PadroneFighter, chiamato a ogni fotogramma dopo la posa. Numeri: gruppo "I passi" di
## data/config/padrone_fighter_own.tres.


class Limb extends RefCounted:
	## Le due ossa che si piegano, quella che non cambia verso, e il punto che tocca terra.
	var upper: String
	var lower: String
	var end: String
	var sole: String
	## Chi ha lo stesso numero si muove insieme; gli altri aspettano che abbia finito.
	var beat: int = 0
	## Dov'è appoggiato (nel mondo), e da dove a dove va mentre fa un passo (time < 0 = non ne fa).
	var planted: bool = false
	var at: Vector3
	var from: Vector3
	var time: float = -1.0
	var lasts: float = 0.0
	## Di quanto è lontano da dove lo vuole il movimento: quando il movimento lo alza da sé, si spegne piano.
	var off: Vector3 = Vector3.ZERO


## Chi si è mosso per ultimo: a parità tocca agli altri.
var _last_beat: int = 1
var _limbs: Array[Limb] = []
var _drop: float = 0.0
## Di quanti gradi pende in avanti.
var _lean: float = 0.0
var _before: Vector3 = Vector3.ZERO
var _speed: Vector3 = Vector3.ZERO


## Un corpo nuovo: con che cosa cammina.
func wear(crawling: bool) -> void:
	_limbs.clear()
	for side: String in ["L", "R"]:
		_limbs.append(_limb("thigh" + side, "shin" + side, "hock" + side, "foot" + side, 0 if side == "L" else 1))
	if crawling:
		# In diagonale, come cammina una bestia.
		for side: String in ["L", "R"]:
			_limbs.append(_limb("arm" + side, "fore" + side, "hand" + side, "hand" + side, 1 if side == "L" else 0))
	forget()


func _limb(upper: String, lower: String, end: String, sole: String, beat: int) -> Limb:
	var out: Limb = Limb.new()
	out.upper = upper
	out.lower = lower
	out.end = end
	out.sole = sole
	out.beat = beat
	return out


## Non tiene più fermo niente: il corpo è comparso altrove, o cammina coi passi suoi.
func forget() -> void:
	for limb: Limb in _limbs:
		limb.planted = false
		limb.time = -1.0
		limb.off = Vector3.ZERO
	_drop = 0.0
	_lean = 0.0
	_before = Vector3.INF
	_speed = Vector3.ZERO


## body = il corpo già messo dov'è, con la posa del movimento.
func walk(body: PadroneFighter, seconds: float) -> void:
	var own: PadroneFighterConfig = body.fighter
	var size: float = body.config.size
	var here: Vector3 = body.stands_at()
	if _before == Vector3.INF:
		_before = here
	if seconds > 0.0:
		_speed = _speed.lerp((here - _before) / seconds, 1.0 - exp(-seconds / 0.04))
		_speed.y = 0.0
		_before = here
	# Chi va di fretta pende in avanti; indietro meno.
	var pace: float = _speed.dot(body.faces()) / (own.step_fast * size)
	_lean = lerpf(_lean, clampf(pace, -0.4, 1.0) * own.step_lean, 1.0 - exp(-seconds / own.step_lean_seconds)) if seconds > 0.0 else _lean
	if absf(_lean) > 0.05:
		body.lean(_lean)
	var goals: PackedVector3Array = PackedVector3Array()
	var deepest: float = 0.0
	for limb: Limb in _limbs:
		var wants: Vector3 = body.joint(limb.sole)
		goals.append(_place(limb, wants, wants.y <= body.sole_height(limb.sole), seconds, own, size))
	for k: int in _limbs.size():
		deepest = maxf(deepest, _short_of(body, _limbs[k], goals[k]))
	_drop = lerpf(_drop, minf(deepest, own.step_drop * size), 1.0 - exp(-seconds / own.step_drop_seconds)) if seconds > 0.0 else _drop
	if _drop > 0.001:
		body.sink(_drop)
	for k: int in _limbs.size():
		_bend(body, _limbs[k], goals[k])


# Dove deve stare questo piede adesso.
func _place(limb: Limb, wants: Vector3, grounded: bool, seconds: float, own: PadroneFighterConfig, size: float) -> Vector3:
	if limb.time >= 0.0:
		return _swing(limb, wants, seconds, own, size)
	if not grounded:
		# Lo alza il movimento: ci torna senza scatti.
		limb.planted = false
		limb.off *= exp(-seconds / own.step_free_seconds)
		return wants + limb.off
	if not limb.planted:
		limb.planted = true
		limb.at = wants + limb.off
		limb.at.y = wants.y
	limb.at.y = wants.y
	limb.off = limb.at - wants
	if limb.off.length() > own.step_reach * size and (_may_step(limb) or limb.off.length() > own.step_longest * 0.75 * size):
		# Rimasto troppo indietro non aspetta più nessuno: se no la zampa lo trascinerebbe.
		limb.from = limb.at
		limb.time = 0.0
		limb.lasts = lerpf(own.step_seconds.x, own.step_seconds.y, clampf(_speed.length() / (own.step_fast * size), 0.0, 1.0))
		_last_beat = limb.beat
		return _swing(limb, wants, seconds, own, size)
	return limb.at


# Tocca a lui se chi va con l'altro tempo è a terra; se sono pronti tutti e due, a chi non si è mosso per ultimo.
func _may_step(limb: Limb) -> bool:
	for other: Limb in _limbs:
		if other.beat != limb.beat and other.time >= 0.0:
			return false
		if other.beat != limb.beat and other.planted and limb.beat == _last_beat and other.off.length() > limb.off.length() * 0.6:
			return false
	return true


func _swing(limb: Limb, wants: Vector3, seconds: float, own: PadroneFighterConfig, size: float) -> Vector3:
	limb.time += seconds
	var share: float = minf(limb.time / limb.lasts, 1.0)
	# Mette il piede davanti a dove sarà il corpo, così ci passa sopra mentre l'altro si alza.
	var ahead: Vector3 = _speed * (limb.lasts - limb.time + limb.lasts * own.step_ahead)
	var to: Vector3 = wants + ahead.limit_length(own.step_longest * size)
	var out: Vector3 = limb.from.lerp(to, smoothstep(0.0, 1.0, share))
	out.y = maxf(wants.y, limb.at.y) + pow(sin(PI * share), 0.6) * own.step_lift * size * clampf(limb.from.distance_to(to) / (own.step_longest * size), 0.8, 1.0)
	limb.off = out - wants
	if share >= 1.0:
		limb.time = -1.0
		limb.planted = true
		limb.at = Vector3(out.x, wants.y, out.z)
	return out


# Di quanto deve scendere il corpo perché questo piede arrivi al suo posto.
func _short_of(body: PadroneFighter, limb: Limb, goal: Vector3) -> float:
	var top: Vector3 = body.joint(limb.upper)
	var middle: Vector3 = body.joint(limb.lower)
	var end: Vector3 = body.joint(limb.end)
	var to: Vector3 = goal + end - body.joint(limb.sole)
	var long: float = (top.distance_to(middle) + middle.distance_to(end)) * 0.985
	var away: float = Vector2(top.x - to.x, top.z - to.z).length()
	return maxf(top.y - to.y - sqrt(maxf(long * long - away * away, 0.0)), 0.0) if away < long else top.y - to.y


# Piega la zampa perché il piede stia in goal: il piede tiene il verso che aveva, il ginocchio la sua parte.
func _bend(body: PadroneFighter, limb: Limb, goal: Vector3) -> void:
	var top: Vector3 = body.joint(limb.upper)
	var middle: Vector3 = body.joint(limb.lower)
	var end: Vector3 = body.joint(limb.end)
	var to: Vector3 = goal + end - body.joint(limb.sole)
	if to.distance_to(end) < 0.004:
		return
	var a: float = top.distance_to(middle)
	var b: float = middle.distance_to(end)
	var far: float = clampf(top.distance_to(to), absf(a - b) * 1.02, (a + b) * 0.998)
	var way: Vector3 = top.direction_to(to)
	# Da che parte sta il ginocchio, girato quanto è girata la zampa.
	var turned: Basis = Basis(Quaternion(top.direction_to(end), way))
	var knee: Vector3 = turned * (middle - top)
	knee = (knee - way * knee.dot(way)).normalized()
	var along: float = (a * a - b * b + far * far) / (2.0 * far)
	var bent: Vector3 = top + way * along + knee * sqrt(maxf(a * a - along * along, 0.0))
	var kept: Basis = body.bone_basis(limb.end)
	var swung: Quaternion = Quaternion(top.direction_to(middle), top.direction_to(bent))
	body.turn_bone(limb.upper, swung)
	body.turn_bone(limb.lower, Quaternion(body.joint(limb.lower).direction_to(body.joint(limb.end)), body.joint(limb.lower).direction_to(top + way * far)))
	body.set_bone_basis(limb.end, kept)
	if limb.upper.begins_with("thigh"):
		# Le falde vanno con la gamba, se no lei le buca.
		for flap: String in body.fighter.step_flaps:
			var name: String = flap if flap == "flapB" else flap + limb.upper.right(1)
			body.turn_bone(name, Quaternion.IDENTITY.slerp(swung, body.fighter.step_flaps[flap]))
