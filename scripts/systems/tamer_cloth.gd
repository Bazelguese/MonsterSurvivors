class_name TamerCloth
extends RefCounted
## Cappotto e sciarpa del domatore in 3D: ogni osso della stoffa è una punta con un peso, tirata
## verso la posa del movimento e frenata dall'aria. Così resta indietro quando lui parte, va avanti
## quando frena, si apre quando gira, e da ferma la muove un filo di vento.
## Lo usa TamerModel, dopo aver fatto avanzare il movimento. Numeri: data/config/tamer_model.tres, "Stoffa".

## Un osso di stoffa. asked = come lo vuole il movimento, written = come l'ha lasciato la stoffa.
class Link:
	var bone: int
	var parent: int
	var tip: Vector3
	var scarf: bool
	var depth: int
	var side: float
	var asked: Quaternion
	var written: Quaternion
	var spot: Vector3
	var speed: Vector3
	var goal: Vector3

const COAT: Array[String] = ["backL", "backlowL", "backR", "backlowR", "frontL", "frontlowL", "frontR", "frontlowR"]
const SCARF: Array[String] = ["tail0", "tail1", "tail2", "tail3", "short0", "short1"]
const LEGS: Array[String] = ["thighL", "shinL", "shinL", "footL", "thighR", "shinR", "shinR", "footR"]
const STEP: float = 1.0 / 60.0

var _skeleton: Skeleton3D
var _config: TamerModelConfig
var _links: Array[Link] = []
var _legs: PackedInt32Array = PackedInt32Array()
var _clock: float = 0.0
var _root: Vector3
var _fresh: bool = true


func setup(skeleton: Skeleton3D, config: TamerModelConfig) -> void:
	_skeleton = skeleton
	_config = config
	for names: Array[String] in [COAT, SCARF]:
		for id: String in names:
			_add(id, names == SCARF)
	for id: String in LEGS:
		_legs.append(skeleton.find_bone(id))


## Da capo, nella posa del movimento: quando il corpo cambia posto di colpo.
func reset() -> void:
	_fresh = true


## step = secondi di gioco passati, going = velocità sul terreno (per lo sbattere della corsa).
func follow(step: float, going: float) -> void:
	for link: Link in _links:
		# Un movimento finito non riscrive le ossa: vale ancora quello che aveva chiesto.
		var now: Quaternion = _skeleton.get_bone_pose_rotation(link.bone)
		if not now.is_equal_approx(link.written):
			link.asked = now
	var root: Transform3D = _skeleton.global_transform
	var moved: Vector3 = root.origin - _root
	_root = root.origin
	if moved.length() > _config.cloth_jump:
		for link: Link in _links:
			link.spot += moved
			link.goal += moved
	var rounds: int = clampi(ceili(step / STEP), 1, 6)
	for round_index: int in rounds:
		_clock += step / rounds
		_settle(root, root.affine_inverse(), step / rounds, going)
	_fresh = false


## Quanto la punta di un osso è spostata da dove la vuole il movimento, nel mondo (per le prove).
func pull_of(id: String) -> Vector3:
	var bone: int = _skeleton.find_bone(id)
	for link: Link in _links:
		if link.bone == bone:
			var parent: Transform3D = _skeleton.get_bone_global_pose(link.parent)
			var pose: Transform3D = parent * Transform3D(Basis(link.asked), _skeleton.get_bone_pose_position(bone))
			return link.spot - _skeleton.global_transform * (pose * link.tip)
	return Vector3.ZERO


func _add(id: String, scarf: bool) -> void:
	var link: Link = Link.new()
	link.bone = _skeleton.find_bone(id)
	link.parent = _skeleton.get_bone_parent(link.bone)
	link.scarf = scarf
	link.side = -1.0 if id.ends_with("R") else 1.0
	link.depth = id.right(1).to_int() if scarf else int(id.contains("low"))
	var kids: PackedInt32Array = _skeleton.get_bone_children(link.bone)
	# L'ultimo osso di una falda è lungo quanto quello prima.
	link.tip = _skeleton.get_bone_rest(kids[0] if not kids.is_empty() else link.bone).origin
	link.asked = _skeleton.get_bone_pose_rotation(link.bone)
	link.written = Quaternion(0.0, 0.0, 0.0, 0.0)
	_links.append(link)


func _settle(root: Transform3D, back: Transform3D, step: float, going: float) -> void:
	for link: Link in _links:
		var parent: Transform3D = _skeleton.get_bone_global_pose(link.parent)
		var head: Vector3 = parent * _skeleton.get_bone_pose_position(link.bone)
		var asked: Basis = parent.basis.orthonormalized() * Basis(link.asked)
		var goal: Vector3 = root * (head + asked * link.tip)
		var from: Vector3 = root * head
		if _fresh:
			link.spot = goal
			link.speed = Vector3.ZERO
			link.goal = goal
		var stiff: float = _config.scarf_stiffness if link.scarf else _config.coat_stiffness
		var air: float = _config.scarf_air if link.scarf else _config.coat_air
		var calm: float = _config.scarf_damping if link.scarf else _config.coat_damping
		var carried: Vector3 = (goal - link.goal) / step
		link.goal = goal
		var before: Vector3 = link.spot
		# Molla e aria messe tutte e due "alla fine del passo": non esplode mai, nemmeno a scatti.
		link.speed = (link.speed + ((goal - link.spot) * stiff + _wind(link, root.basis, going) * air + carried * calm) * step) / (1.0 + (air + calm) * step + stiff * step * step)
		link.spot += link.speed * step
		if not link.scarf:
			link.spot = _off_legs(link.spot, root)
		var length: float = from.distance_to(goal)
		var want: Vector3 = (goal - from) / length
		var way: Vector3 = (link.spot - from).normalized()
		var angle: float = want.angle_to(way)
		var most: float = deg_to_rad(_config.scarf_limit if link.scarf else _config.coat_limit)
		if angle > most:
			way = want.slerp(way, most / angle).normalized()
		link.spot = from + way * length
		link.speed = (link.spot - before) / step
		if _fresh:
			link.speed = Vector3.ZERO
		var here: Vector3 = (back * link.spot - head).normalized()
		var turned: Quaternion = Quaternion((asked * link.tip).normalized(), here) * asked.get_rotation_quaternion()
		link.written = (parent.basis.get_rotation_quaternion().inverse() * turned).normalized()
		_skeleton.set_bone_pose_rotation(link.bone, link.written)
		link.written = _skeleton.get_bone_pose_rotation(link.bone)


# Un filo di vento sempre, a folate; correndo, la stoffa sbatte.
func _wind(link: Link, basis: Basis, going: float) -> Vector3:
	var gust: float = 0.6 + 0.4 * sin(_clock * 1.7) * sin(_clock * 0.6 + 1.0)
	var wave: float = sin(_clock * _config.flap_speed - link.depth * 1.1 + link.side * 0.7)
	var across: Vector3 = basis.x.normalized() * link.side * wave * 0.6 + Vector3.UP * sin(_clock * _config.flap_speed * 0.8 - link.depth * 1.1)
	return _config.wind * gust * (1.0 + 0.35 * wave) + across * going * _config.flap


# Fuori dalle gambe: se no la falda le attraversa.
func _off_legs(spot: Vector3, root: Transform3D) -> Vector3:
	for k: int in range(0, _legs.size(), 2):
		var a: Vector3 = root * _skeleton.get_bone_global_pose(_legs[k]).origin
		var b: Vector3 = root * _skeleton.get_bone_global_pose(_legs[k + 1]).origin
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(spot, a, b)
		var away: Vector3 = spot - near
		var room: float = _config.leg_radius * root.basis.y.length()
		if away.length() < room and away.length() > 0.001:
			spot = near + away.normalized() * room
	return spot
