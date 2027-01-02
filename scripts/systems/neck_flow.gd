class_name NeckFlow
extends RefCounted
## Il collo del Cercatore fra un movimento e il prossimo. Mescolando le rotazioni delle ossa una per una la testa, in
## cima a quattordici, volerebbe per aria: qui si va da una strada del collo all'altra, tratto per tratto. Comincia la
## base, e la testa, che pesa, arriva per ultima.

const JOINTS: int = 14
## Fin dove dall'osso della testa il collare di lei è fra i denti, e da quello della mano è in mano.
const BITTEN: float = 0.75
const HELD: float = 1.1

var _bones: Skeleton3D
## neck1…neck14 e la testa.
var _chain: PackedInt32Array = []
var _stem: int = -1
## Com'era alla partenza, contato dalle spalle: dove nasce, i tratti, come sono girate le ossa.
var _was_root: Vector3
var _was: PackedVector3Array = []
var _was_turned: Array[Quaternion] = []
## Il collare, visto dai denti, dalla mano e da terra.
var _hers: int = -1
var _holders: PackedInt32Array = []
var _last_link: int = -1
var _was_held: Array[Transform3D] = []
var _since: float = 0.0
var _long: float = 0.0
## Fin quando lo tiene lui: le altre ossa possono metterci di più ad arrivare.
var _until: float = 0.0


func setup(bones: Skeleton3D) -> void:
	_bones = bones
	_stem = bones.find_bone("upper")
	for k: int in JOINTS:
		_chain.append(bones.find_bone("neck%d" % (k + 1)))
	_chain.append(bones.find_bone("head"))
	_hers = bones.find_bone("hers")
	_holders = [bones.find_bone("head"), bones.find_bone("handR"), bones.find_bone("root")]
	_last_link = bones.find_bone("leash13")


## Da adesso va da com'è a dove lo vuole il movimento nuovo, in tanti secondi; il resto del corpo in rest_of_body.
func leave(seconds: float, rest_of_body: float) -> void:
	_long = seconds
	_until = maxf(seconds, rest_of_body * 2.0) + 0.2
	_since = 0.0
	if seconds <= 0.0:
		return
	var stem: Transform3D = _bones.get_bone_global_pose(_stem).affine_inverse()
	_was.clear()
	_was_turned.clear()
	var at: PackedVector3Array = []
	for bone: int in _chain:
		var here: Transform3D = stem * _bones.get_bone_global_pose(bone)
		at.append(here.origin)
		_was_turned.append(here.basis.get_rotation_quaternion())
	_was_held.clear()
	for holder: int in _holders:
		_was_held.append(_bones.get_bone_global_pose(holder).affine_inverse() * _bones.get_bone_global_pose(_hers))
	_was_root = at[0]
	for k: int in JOINTS:
		_was.append(at[k + 1] - at[k])


func is_over() -> bool:
	return _since >= _until


func forget() -> void:
	_until = 0.0


## Mette il collo a metà strada. to è il movimento nuovo, al secondo moment; lag è quanto la testa ritarda sulla base, in
## parte del tempo. Torna dove deve finire il guinzaglio, che è legato al collare.
func step(seconds: float, to: Animation, moment: float, lag: float) -> Vector3:
	_since += seconds
	var goals: Array[Transform3D] = _goals(to, moment)
	var root: Vector3 = _was_root.lerp(goals[0].origin, _share(0.0, lag))
	var at: PackedVector3Array = [root]
	for k: int in JOINTS:
		var share: float = _share((k + 1.0) / JOINTS, lag)
		var goal: Vector3 = goals[k + 1].origin - goals[k].origin
		at.append(at[k] + _between(_was[k], goal, share))
	# Quello che manca alla testa per essere dov'è il movimento si recupera lungo tutto il collo.
	var end: Vector3 = _whole(_was).lerp(_whole_of(goals), _share(1.0, lag)) + root - at[JOINTS]
	var stem: Transform3D = _bones.get_bone_global_pose(_stem)
	var dad: Transform3D = stem
	for k: int in JOINTS + 1:
		var along: float = float(k) / JOINTS
		var turned: Quaternion = _was_turned[k].slerp(goals[k].basis.get_rotation_quaternion(), _share(along, lag))
		var here: Transform3D = stem * Transform3D(Basis(turned), at[k] + end * smoothstep(0.0, 1.0, along))
		var local: Transform3D = dad.affine_inverse() * here
		_bones.set_bone_pose_position(_chain[k], local.origin)
		_bones.set_bone_pose_rotation(_chain[k], local.basis.get_rotation_quaternion())
		dad = here
	return _hold(to, moment, _share(1.0, lag))


# Il collare resta a chi lo tiene, prima e dopo: i denti, la mano, o la terra.
func _hold(to: Animation, moment: float, share: float) -> Vector3:
	var goal: Transform3D = _pure(to, moment, _hers)
	var will: Array[Transform3D] = []
	for holder: int in _holders:
		will.append(_pure(to, moment, holder).affine_inverse() * goal)
	var who: int = 2
	if maxf(_was_held[0].origin.length(), will[0].origin.length()) < BITTEN:
		who = 0
	elif minf(_was_held[1].origin.length(), will[1].origin.length()) < HELD:
		who = 1
	var place: Transform3D = _bones.get_bone_global_pose(_holders[who]) * _was_held[who].interpolate_with(will[who], share)
	_bones.set_bone_global_pose(_hers, place)
	return place * (goal.affine_inverse() * _pure(to, moment, _last_link).origin)


# Quanto è già arrivato quel punto del collo (0 la base, 1 la testa).
func _share(along: float, lag: float) -> float:
	return smoothstep(0.0, 1.0, clampf((_since / _long - lag * along) / (1.0 - lag), 0.0, 1.0))


# Un tratto fra due versi: gira, non si accorcia.
func _between(a: Vector3, b: Vector3, share: float) -> Vector3:
	var long: float = lerpf(a.length(), b.length(), share)
	var from: Vector3 = a.normalized()
	var to: Vector3 = b.normalized()
	if from.dot(to) < -0.98:
		return from.lerp(to, share).normalized() * long
	return from.slerp(to, share) * long


func _whole(ways: PackedVector3Array) -> Vector3:
	var sum: Vector3 = Vector3.ZERO
	for way: Vector3 in ways:
		sum += way
	return sum


func _whole_of(goals: Array[Transform3D]) -> Vector3:
	return goals[JOINTS].origin - goals[0].origin


# Dove il movimento vuole ogni osso del collo, contato dalle spalle.
func _goals(to: Animation, moment: float) -> Array[Transform3D]:
	var made: Array[Transform3D] = []
	var dad: Transform3D = Transform3D.IDENTITY
	for bone: int in _chain:
		dad = dad * _local(to, moment, bone)
		made.append(dad)
	return made


# Dove il movimento vuole un osso, contato da terra.
func _pure(to: Animation, moment: float, bone: int) -> Transform3D:
	var place: Transform3D = _local(to, moment, bone)
	var dad: int = _bones.get_bone_parent(bone)
	return place if dad < 0 else _pure(to, moment, dad) * place


func _local(to: Animation, moment: float, bone: int) -> Transform3D:
	var path: NodePath = NodePath(String(to.track_get_path(0).get_concatenated_names()) + ":" + _bones.get_bone_name(bone))
	var place: int = to.find_track(path, Animation.TYPE_POSITION_3D)
	var turn: int = to.find_track(path, Animation.TYPE_ROTATION_3D)
	var rest: Transform3D = _bones.get_bone_rest(bone)
	return Transform3D(Basis(to.rotation_track_interpolate(turn, moment)) if turn >= 0 else rest.basis, to.position_track_interpolate(place, moment) if place >= 0 else rest.origin)
