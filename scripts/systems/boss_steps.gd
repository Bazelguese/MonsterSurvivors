class_name BossSteps
extends RefCounted
## I passi di un boss mentre si sposta dentro un altro movimento: ogni piede che tocca terra resta dov'è, e si sposta
## solo facendo un passo. Il movimento sotto non lo sa: qui gambe (e braccia, se ci si appoggia) si piegano finché ogni
## piede sta al suo posto, e il bacino scende se le gambe non ci arrivano. Come PadroneSteps, per chiunque abbia le ossa.
## Lo chiama a ogni fotogramma, dopo la posa, chi ha il corpo (SeekerFighter). Numeri: StepsConfig.


class Limb extends RefCounted:
	## Le due ossa che si piegano, quella che non cambia verso, e il punto che tocca terra (e sotto che altezza la tocca).
	var upper: String
	var lower: String
	var end: String
	var sole: String
	var low: float = 0.0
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


var config: StepsConfig
## Quante volte è più grande del modello.
var size: float = 1.0

var _bones: Skeleton3D
## Il corpo che si sposta: è lui che scende e pende.
var _body: Node3D
var _ids: Dictionary[String, int] = {}
var _limbs: Array[Limb] = []
## Chi si è mosso per ultimo: a parità tocca agli altri.
var _last_beat: int = 1
var _drop: float = 0.0
var _lean: float = 0.0
var _before: Vector3 = Vector3.INF
var _speed: Vector3 = Vector3.ZERO


func setup(body: Node3D, bones: Skeleton3D, numbers: StepsConfig, grown: float) -> void:
	_body = body
	_bones = bones
	config = numbers
	size = grown
	for k: int in bones.get_bone_count():
		_ids[bones.get_bone_name(k)] = k


func bare() -> void:
	_limbs.clear()
	forget()


## Cammina anche con questa zampa. low: sotto che altezza (a grandezza 1) il punto sole è appoggiato.
func add(upper: String, lower: String, end: String, sole: String, low: float, beat: int) -> void:
	var limb: Limb = Limb.new()
	limb.upper = upper
	limb.lower = lower
	limb.end = end
	limb.sole = sole
	limb.low = low
	limb.beat = beat
	_limbs.append(limb)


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


## Dopo la posa del movimento, col corpo già messo dov'è.
func walk(seconds: float) -> void:
	# Dove li vuole il movimento, prima che il corpo penda e scenda: se no pendendo sembrerebbero alzati.
	var wanted: PackedVector3Array = PackedVector3Array()
	for limb: Limb in _limbs:
		wanted.append(_joint(limb.sole))
	var here: Vector3 = _body.global_position
	if _before == Vector3.INF:
		_before = here
	if seconds > 0.0:
		_speed = _speed.lerp((here - _before) / seconds, 1.0 - exp(-seconds / 0.04))
		_speed.y = 0.0
		_before = here
		# Chi va di fretta pende in avanti; indietro meno.
		var pace: float = _speed.dot(_body.global_basis.z.normalized()) / (config.fast * size)
		_lean = lerpf(_lean, clampf(pace, -0.4, 1.0) * config.lean, 1.0 - exp(-seconds / config.lean_seconds))
	if absf(_lean) > 0.05:
		_body.basis = _body.basis * Basis(Vector3.RIGHT, deg_to_rad(_lean))
	var goals: PackedVector3Array = PackedVector3Array()
	var deepest: float = 0.0
	for k: int in _limbs.size():
		goals.append(_place(_limbs[k], wanted[k], seconds))
		deepest = maxf(deepest, _short_of(_limbs[k], goals[k]))
	if seconds > 0.0:
		_drop = lerpf(_drop, minf(deepest, config.drop * size), 1.0 - exp(-seconds / config.drop_seconds))
	if _drop > 0.001:
		_body.global_position.y -= _drop
	for k: int in _limbs.size():
		_bend(_limbs[k], goals[k])


# Dove deve stare questo piede adesso.
func _place(limb: Limb, wants: Vector3, seconds: float) -> Vector3:
	if limb.time >= 0.0:
		return _swing(limb, wants, seconds)
	if wants.y > limb.low * size:
		# Lo alza il movimento: ci torna senza scatti.
		limb.planted = false
		limb.off *= exp(-seconds / config.free_seconds)
		return wants + limb.off
	if not limb.planted:
		limb.planted = true
		limb.at = wants + limb.off
	limb.at.y = wants.y
	limb.off = limb.at - wants
	if limb.off.length() > config.reach * size and (_may_step(limb) or limb.off.length() > config.longest * 0.75 * size):
		# Rimasto troppo indietro non aspetta più nessuno: se no la gamba lo trascinerebbe.
		limb.from = limb.at
		limb.time = 0.0
		limb.lasts = lerpf(config.seconds.x, config.seconds.y, clampf(_speed.length() / (config.fast * size), 0.0, 1.0))
		_last_beat = limb.beat
		return _swing(limb, wants, seconds)
	return limb.at


# Tocca a lui se chi va con l'altro tempo è a terra; se sono pronti tutti e due, a chi non si è mosso per ultimo.
func _may_step(limb: Limb) -> bool:
	for other: Limb in _limbs:
		if other.beat != limb.beat and other.time >= 0.0:
			return false
		if other.beat != limb.beat and other.planted and limb.beat == _last_beat and other.off.length() > limb.off.length() * 0.6:
			return false
	return true


func _swing(limb: Limb, wants: Vector3, seconds: float) -> Vector3:
	limb.time += seconds
	var share: float = minf(limb.time / limb.lasts, 1.0)
	# Mette il piede davanti a dove sarà il corpo, così ci passa sopra mentre l'altro si alza.
	var ahead: Vector3 = _speed * (limb.lasts - limb.time + limb.lasts * config.ahead)
	var to: Vector3 = wants + ahead.limit_length(config.longest * size)
	var out: Vector3 = limb.from.lerp(to, smoothstep(0.0, 1.0, share))
	out.y = maxf(wants.y, limb.at.y) + pow(sin(PI * share), 0.6) * config.lift * size * clampf(limb.from.distance_to(to) / (config.longest * size), 0.5, 1.0)
	limb.off = out - wants
	if share >= 1.0:
		limb.time = -1.0
		limb.planted = true
		limb.at = Vector3(out.x, wants.y, out.z)
	return out


# Di quanto deve scendere il corpo perché questo piede arrivi al suo posto.
func _short_of(limb: Limb, goal: Vector3) -> float:
	var top: Vector3 = _joint(limb.upper)
	var middle: Vector3 = _joint(limb.lower)
	var end: Vector3 = _joint(limb.end)
	var to: Vector3 = goal + end - _joint(limb.sole)
	var long: float = (top.distance_to(middle) + middle.distance_to(end)) * 0.985
	var away: float = Vector2(top.x - to.x, top.z - to.z).length()
	return maxf(top.y - to.y - sqrt(maxf(long * long - away * away, 0.0)), 0.0) if away < long else top.y - to.y


# Piega la zampa perché il piede stia in goal: il piede tiene il verso che aveva, il ginocchio la sua parte.
func _bend(limb: Limb, goal: Vector3) -> void:
	var top: Vector3 = _joint(limb.upper)
	var middle: Vector3 = _joint(limb.lower)
	var end: Vector3 = _joint(limb.end)
	var to: Vector3 = goal + end - _joint(limb.sole)
	if to.distance_to(end) < 0.004:
		return
	var a: float = top.distance_to(middle)
	var b: float = middle.distance_to(end)
	var far: float = clampf(top.distance_to(to), absf(a - b) * 1.02, (a + b) * 0.998)
	var way: Vector3 = top.direction_to(to)
	# Da che parte sta il ginocchio, girato quanto è girata la zampa.
	var knee: Vector3 = Basis(Quaternion(top.direction_to(end), way)) * (middle - top)
	knee = (knee - way * knee.dot(way)).normalized()
	var along: float = (a * a - b * b + far * far) / (2.0 * far)
	var bent: Vector3 = top + way * along + knee * sqrt(maxf(a * a - along * along, 0.0))
	var kept: Basis = _basis_of(limb.end)
	_turn(limb.upper, Quaternion(top.direction_to(middle), top.direction_to(bent)))
	_turn(limb.lower, Quaternion(_joint(limb.lower).direction_to(_joint(limb.end)), _joint(limb.lower).direction_to(top + way * far)))
	_set_basis(limb.end, kept)


func _joint(bone: String) -> Vector3:
	return _bones.global_transform * _bones.get_bone_global_pose(_ids[bone]).origin


func _basis_of(bone: String) -> Basis:
	return _bones.global_basis.orthonormalized() * _bones.get_bone_global_pose(_ids[bone]).basis.orthonormalized()


# Quell'osso guarda dove si dice (nel mondo), chiunque sia girato sopra di lui.
func _set_basis(bone: String, wanted: Basis) -> void:
	var parent: Basis = _basis_of(_bones.get_bone_name(_bones.get_bone_parent(_ids[bone])))
	_bones.set_bone_pose_rotation(_ids[bone], (parent.inverse() * wanted).get_rotation_quaternion())


func _turn(bone: String, by: Quaternion) -> void:
	_set_basis(bone, Basis(by) * _basis_of(bone))
