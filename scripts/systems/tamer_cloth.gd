class_name TamerCloth
extends RefCounted
## Cappotto e sciarpa del domatore in 3D: ogni osso della stoffa è una punta con un peso, tirata
## verso la posa del movimento e frenata dall'aria. Così resta indietro quando lui parte, va avanti
## quando frena, si apre quando gira, e da ferma la muove un filo di vento.
## Il cappotto è una rete: quattro file di tre pezzi per lato, da davanti a dietro. Le gambe la
## spingono in fuori (mai attraverso) e ogni fila si tira dietro quelle accanto.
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
	# Solo per il cappotto: il pezzo sopra, quello accanto nella fila prima, quanto sono distanti da
	# fermi, da che parte sta il fuori (visto dal bacino), dove comincia adesso.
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
## Tallone e punta dello stivale, rispetto alla caviglia (come li fa tools/tamer_model.py).
const HEEL: Vector3 = Vector3(0.0, -0.045, -0.06)
const TOE: Vector3 = Vector3(0.0, -0.055, 0.14)
const STEP: float = 1.0 / 60.0

var _skeleton: Skeleton3D
var _config: TamerModelConfig
var _links: Array[Link] = []
var _legs: PackedInt32Array = PackedInt32Array()
var _hips: int
# Le gambe di adesso, a tratti: inizio e fine, nel mondo.
var _bars: PackedVector3Array = PackedVector3Array()
var _clock: float = 0.0
var _root: Vector3
var _fresh: bool = true


func setup(skeleton: Skeleton3D, config: TamerModelConfig) -> void:
	_skeleton = skeleton
	_config = config
	_hips = skeleton.find_bone("hips")
	for id: String in coat():
		_add(id, false)
	for id: String in SCARF:
		_add(id, true)
	for id: String in LEGS:
		_legs.append(skeleton.find_bone(id))
	_bars.resize(12)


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
	if not scarf:
		var tip: Vector3 = _rest_tip(link)
		link.out = Vector3(tip.x, 0.0, tip.z).normalized()
		if link.depth > 0:
			link.above = _links[-1]
		if id.substr(5, 1).to_int() > 0:
			link.beside = _links[_links.size() - LINKS]
			link.gap = tip.distance_to(_rest_tip(link.beside))
	_links.append(link)


func _rest_tip(link: Link) -> Vector3:
	return _skeleton.get_bone_global_rest(link.bone) * link.tip


func _settle(root: Transform3D, back: Transform3D, step: float, going: float) -> void:
	_find_legs(root)
	# Prima ogni pezzo va dove lo portano molla, aria e peso; poi le gambe lo spingono fuori.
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


func _find_legs(root: Transform3D) -> void:
	for side: int in 2:
		var knee: Vector3 = root * _skeleton.get_bone_global_pose(_legs[side * 3 + 1]).origin
		var foot: Transform3D = root * _skeleton.get_bone_global_pose(_legs[side * 3 + 2])
		_bars[side * 6] = root * _skeleton.get_bone_global_pose(_legs[side * 3]).origin
		_bars[side * 6 + 1] = knee
		_bars[side * 6 + 2] = knee
		_bars[side * 6 + 3] = foot.origin
		_bars[side * 6 + 4] = foot * HEEL
		_bars[side * 6 + 5] = foot * TOE


# Il cappotto fuori dalle gambe: prima i pezzi in alto, poi quelli che ci pendono sotto.
func _push_out(root: Transform3D) -> void:
	var size: float = root.basis.y.length()
	var turn: Basis = root.basis.orthonormalized() * _skeleton.get_bone_global_pose(_hips).basis.orthonormalized()
	for again: int in _config.coat_rounds:
		for link: Link in _links:
			if link.scarf:
				continue
			var head: Vector3 = link.above.spot if link.above != null else link.head
			var out: Vector3 = turn * link.out
			var spot: Vector3 = _off_legs(link.spot, out, _config.leg_radius * size, size)
			# Anche a metà del pezzo: la coscia alzata lo tocca lì. Si sposta la punta del doppio.
			var middle: Vector3 = (head + spot) * 0.5
			spot += (_off_legs(middle, out, _config.leg_radius * _config.leg_middle * size, size) - middle) * 2.0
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


func _off_legs(spot: Vector3, out: Vector3, room: float, size: float) -> Vector3:
	for k: int in range(0, _bars.size(), 2):
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(spot, _bars[k], _bars[k + 1])
		var away: Vector3 = spot - near
		if away.length_squared() >= room * room and away.dot(out) > -room:
			continue
		# Sempre dalla parte di fuori: se la gamba l'ha già passata, la riporta indietro.
		var inside: float = away.dot(out)
		if inside < 0.0:
			away -= out * inside
			if away.length_squared() >= room * room:
				continue
		away += out * 0.02 * size
		spot = near + away.normalized() * room
	return spot
