class_name TamerCloth
extends RefCounted
## Cappotto e sciarpa del domatore in 3D: ogni osso della stoffa è una punta con un peso, tirata
## verso la posa del movimento e frenata dall'aria. Così resta indietro quando lui parte, va avanti
## quando frena, si apre quando gira, e da ferma la muove un filo di vento.
## Il cappotto è una rete: quattro file di tre pezzi per lato, da davanti a dietro. Le gambe la
## spingono in fuori (mai attraverso) e ogni fila si tira dietro quelle accanto. Allo stesso modo
## braccia e schiena spingono le code della sciarpa, sempre all'indietro.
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
	# Il pezzo sopra, da che parte sta il fuori (visto dal bacino, per la sciarpa dal petto), dove
	# comincia adesso; solo per il cappotto, il pezzo accanto nella fila prima e quanto distano da fermi.
	var above: Link
	var beside: Link
	var gap: float
	var length: float
	var out: Vector3
	var head: Vector3

const CHAINS: int = 4
const LINKS: int = 3
const SCARF: Array[String] = ["tail0", "tail1", "tail2", "tail3", "short0", "short1"]
const LEGS: Array[String] = ["thighL", "shinL", "footL", "thighR", "shinR", "footR"]
const ARMS: Array[String] = ["armL", "foreL", "handL", "armR", "foreR", "handR"]
## Tallone e punta dello stivale, rispetto alla caviglia (come li fa tools/tamer_model.py).
const HEEL: Vector3 = Vector3(0.0, -0.045, -0.06)
const TOE: Vector3 = Vector3(0.0, -0.055, 0.14)
## La punta delle dita rispetto al polso, a sinistra; la schiena rispetto al petto: due tratti in piedi.
const FINGERS: Vector3 = Vector3(0.09, -0.12, 0.0)
const BACK_LOW: Vector3 = Vector3(0.17, -0.25, -0.05)
const BACK_HIGH: Vector3 = Vector3(0.14, 0.13, 0.0)
const STEP: float = 1.0 / 60.0

var _skeleton: Skeleton3D
var _config: TamerModelConfig
var _links: Array[Link] = []
var _legs: PackedInt32Array = PackedInt32Array()
var _arms: PackedInt32Array = PackedInt32Array()
var _hips: int
var _chest: int
# Il corpo di adesso, a tratti (inizio e fine, nel mondo): gambe, braccia, schiena.
var _leg_bars: PackedVector3Array = PackedVector3Array()
var _arm_bars: PackedVector3Array = PackedVector3Array()
var _back_bars: PackedVector3Array = PackedVector3Array()
# Quanto la schiena sporge dai suoi tratti: con la mantellina è più grossa.
var _back_depth: float = 0.0
var _clock: float = 0.0
var _root: Vector3
var _fresh: bool = true


func setup(skeleton: Skeleton3D, config: TamerModelConfig, body: MeshInstance3D) -> void:
	_skeleton = skeleton
	_config = config
	_hips = skeleton.find_bone("hips")
	_chest = skeleton.find_bone("chest")
	for id: String in coat():
		_add(id, false)
	for id: String in SCARF:
		_add(id, true)
	for id: String in LEGS:
		_legs.append(skeleton.find_bone(id))
	for id: String in ARMS:
		_arms.append(skeleton.find_bone(id))
	_leg_bars.resize(12)
	_arm_bars.resize(12)
	_back_bars.resize(4)
	_back_depth = _measure_back(body)


## I nomi delle ossa del cappotto: lato, fila (0 davanti, 3 dietro), pezzo (0 in alto).
static func coat() -> Array[String]:
	var names: Array[String] = []
	for side: String in ["L", "R"]:
		for chain: int in CHAINS:
			for part: int in LINKS:
				names.append("coat%s%d%d" % [side, chain, part])
	return names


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
	link.side = -1.0 if id.begins_with("coatR") else 1.0
	link.depth = id.right(1).to_int()
	var kids: PackedInt32Array = _skeleton.get_bone_children(link.bone)
	# L'ultimo osso di una falda è lungo quanto quello prima.
	link.tip = _skeleton.get_bone_rest(kids[0] if not kids.is_empty() else link.bone).origin
	link.asked = _skeleton.get_bone_pose_rotation(link.bone)
	link.written = Quaternion(0.0, 0.0, 0.0, 0.0)
	link.length = link.tip.length()
	if link.depth > 0:
		link.above = _links[-1]
	if scarf:
		link.out = Vector3.FORWARD
	else:
		var tip: Vector3 = _rest_tip(link)
		link.out = Vector3(tip.x, 0.0, tip.z).normalized()
		if id.substr(5, 1).to_int() > 0:
			link.beside = _links[_links.size() - LINKS]
			link.gap = tip.distance_to(_rest_tip(link.beside))
	_links.append(link)


# Il punto più indietro di quello che ha addosso all'altezza delle scapole, dal modello.
func _measure_back(body: MeshInstance3D) -> float:
	var arrays: Array = body.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var amounts: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var chest: Vector3 = _skeleton.get_bone_global_rest(_chest).origin
	var depth: float = 0.0
	var joint: int = -1
	for k: int in body.skin.get_bind_count():
		if body.skin.get_bind_bone(k) == _chest or body.skin.get_bind_name(k) == &"chest":
			joint = k
	for k: int in points.size():
		var spot: Vector3 = points[k] - chest
		if absf(spot.y) > BACK_HIGH.y:
			continue
		for j: int in 4:
			if joints[k * 4 + j] == joint and amounts[k * 4 + j] > 0.5:
				depth = maxf(depth, BACK_LOW.z - spot.z)
	return depth


func _rest_tip(link: Link) -> Vector3:
	return _skeleton.get_bone_global_rest(link.bone) * link.tip


func _settle(root: Transform3D, back: Transform3D, step: float, going: float) -> void:
	_find_body(root)
	# Prima ogni pezzo va dove lo portano molla, aria e peso; poi il corpo lo spinge fuori.
	for link: Link in _links:
		var parent: Transform3D = _skeleton.get_bone_global_pose(link.parent)
		link.head = root * (parent * _skeleton.get_bone_pose_position(link.bone))
		var want: Vector3 = (root.basis * (parent.basis.orthonormalized() * (Basis(link.asked) * link.tip)))
		_pull(link, link.head + want, root.basis, step, going)
	_push_out(root)
	for link: Link in _links:
		var parent: Transform3D = _skeleton.get_bone_global_pose(link.parent)
		var head: Vector3 = parent * _skeleton.get_bone_pose_position(link.bone)
		var asked: Basis = parent.basis.orthonormalized() * Basis(link.asked)
		var here: Vector3 = (back * link.spot - head).normalized()
		var turned: Quaternion = Quaternion((asked * link.tip).normalized(), here) * asked.get_rotation_quaternion()
		link.written = (parent.basis.get_rotation_quaternion().inverse() * turned).normalized()
		_skeleton.set_bone_pose_rotation(link.bone, link.written)
		link.written = _skeleton.get_bone_pose_rotation(link.bone)


func _pull(link: Link, goal: Vector3, basis: Basis, step: float, going: float) -> void:
	if _fresh:
		link.spot = goal
		link.speed = Vector3.ZERO
		link.goal = goal
		return
	var stiff: float = _config.scarf_stiffness if link.scarf else _config.coat_stiffness
	var air: float = _config.scarf_air if link.scarf else _config.coat_air
	var calm: float = _config.scarf_damping if link.scarf else _config.coat_damping
	var carried: Vector3 = (goal - link.goal) / step
	link.goal = goal
	var before: Vector3 = link.spot
	# Molla e aria messe tutte e due "alla fine del passo": non esplode mai, nemmeno a scatti.
	link.speed = (link.speed + ((goal - link.spot) * stiff + _wind(link, basis, going) * air + carried * calm) * step) / (1.0 + (air + calm) * step + stiff * step * step)
	link.spot += link.speed * step
	var length: float = link.head.distance_to(goal)
	var want: Vector3 = (goal - link.head) / length
	var way: Vector3 = (link.spot - link.head).normalized()
	var angle: float = want.angle_to(way)
	var most: float = deg_to_rad(_config.scarf_limit if link.scarf else _config.coat_limit)
	if angle > most:
		way = want.slerp(way, most / angle).normalized()
	link.spot = link.head + way * length
	link.speed = (link.spot - before) / step


# Un filo di vento sempre, a folate; correndo, la stoffa sbatte.
func _wind(link: Link, basis: Basis, going: float) -> Vector3:
	var gust: float = 0.6 + 0.4 * sin(_clock * 1.7) * sin(_clock * 0.6 + 1.0)
	var wave: float = sin(_clock * _config.flap_speed - link.depth * 1.1 + link.side * 0.7)
	var across: Vector3 = basis.x.normalized() * link.side * wave * 0.6 + Vector3.UP * sin(_clock * _config.flap_speed * 0.8 - link.depth * 1.1)
	return _config.wind * gust * (1.0 + 0.35 * wave) + across * going * _config.flap


func _find_body(root: Transform3D) -> void:
	var chest: Transform3D = root * _skeleton.get_bone_global_pose(_chest)
	for side: int in 2:
		var knee: Vector3 = root * _skeleton.get_bone_global_pose(_legs[side * 3 + 1]).origin
		var foot: Transform3D = root * _skeleton.get_bone_global_pose(_legs[side * 3 + 2])
		_leg_bars[side * 6] = root * _skeleton.get_bone_global_pose(_legs[side * 3]).origin
		_leg_bars[side * 6 + 1] = knee
		_leg_bars[side * 6 + 2] = knee
		_leg_bars[side * 6 + 3] = foot.origin
		_leg_bars[side * 6 + 4] = foot * HEEL
		_leg_bars[side * 6 + 5] = foot * TOE
		var mirror: Vector3 = Vector3(1.0 - side * 2.0, 1.0, 1.0)
		var elbow: Vector3 = root * _skeleton.get_bone_global_pose(_arms[side * 3 + 1]).origin
		var hand: Transform3D = root * _skeleton.get_bone_global_pose(_arms[side * 3 + 2])
		_arm_bars[side * 6] = root * _skeleton.get_bone_global_pose(_arms[side * 3]).origin
		_arm_bars[side * 6 + 1] = elbow
		_arm_bars[side * 6 + 2] = elbow
		_arm_bars[side * 6 + 3] = hand.origin
		_arm_bars[side * 6 + 4] = hand.origin
		_arm_bars[side * 6 + 5] = hand * (FINGERS * mirror)
		_back_bars[side * 2] = chest * (BACK_LOW * mirror)
		_back_bars[side * 2 + 1] = chest * (BACK_HIGH * mirror)


# La stoffa fuori dal corpo: prima i pezzi in alto, poi quelli che ci pendono sotto.
func _push_out(root: Transform3D) -> void:
	var size: float = root.basis.y.length()
	var hips: Basis = root.basis.orthonormalized() * _skeleton.get_bone_global_pose(_hips).basis.orthonormalized()
	var chest: Basis = root.basis.orthonormalized() * _skeleton.get_bone_global_pose(_chest).basis.orthonormalized()
	for again: int in _config.coat_rounds:
		for link: Link in _links:
			var head: Vector3 = link.above.spot if link.above != null else link.head
			var spot: Vector3 = link.spot
			if link.scarf:
				spot = _off(_back_bars, spot, head, chest * link.out, (_back_depth + _config.back_gap) * size, 1.0, size)
				spot = _off(_arm_bars, spot, head, chest * link.out, _config.arm_radius * size, 1.0, size)
			else:
				spot = _off(_leg_bars, spot, head, hips * link.out, _config.leg_radius * size, _config.leg_middle, size)
			if link.beside != null:
				# La stoffa non si allunga: chi è spinto si tira dietro la fila accanto.
				var between: Vector3 = spot - link.beside.spot
				var most: float = link.gap * size * _config.coat_stretch
				var far: float = between.length()
				if far > most:
					var share: Vector3 = between * (0.5 * (far - most) / far)
					spot -= share
					link.beside.spot += share
			link.spot = head + (spot - head).normalized() * link.length * size


# Punta e metà di un pezzo fuori da quei tratti di corpo. La coscia alzata, per esempio, lo tocca a
# metà: allora si sposta la punta del doppio.
func _off(bars: PackedVector3Array, tip: Vector3, head: Vector3, out: Vector3, room: float, middle_share: float, size: float) -> Vector3:
	var spot: Vector3 = _clear(bars, tip, out, room, size)
	var middle: Vector3 = (head + spot) * 0.5
	return spot + (_clear(bars, middle, out, room * middle_share, size) - middle) * 2.0


func _clear(bars: PackedVector3Array, spot: Vector3, out: Vector3, room: float, size: float) -> Vector3:
	for k: int in range(0, bars.size(), 2):
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(spot, bars[k], bars[k + 1])
		var away: Vector3 = spot - near
		if away.length_squared() >= room * room and away.dot(out) > -room:
			continue
		# Sempre dalla parte di fuori: se il corpo l'ha già passata, la riporta indietro.
		var inside: float = away.dot(out)
		if inside < 0.0:
			away -= out * inside
			if away.length_squared() >= room * room:
				continue
		away += out * 0.02 * size
		spot = near + away.normalized() * room
	return spot
