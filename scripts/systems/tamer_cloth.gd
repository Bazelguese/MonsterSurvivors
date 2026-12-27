class_name TamerCloth
extends RefCounted
## Cappotto e sciarpa del domatore in 3D: ogni osso della stoffa è una punta con un peso, tirata
## verso la posa del movimento e frenata dall'aria. Così resta indietro quando lui parte, va avanti
## quando frena, si apre quando gira, e da ferma la muove un filo di vento.
## Il cappotto è una rete: quattro file di quattro pezzi per lato, da davanti a dietro. Le gambe la
## spingono in fuori (mai attraverso) e ogni fila si tira dietro quelle accanto. È appeso alla cintola,
## che segue il busto solo un po': se girasse tutto con lui, una falda finirebbe davanti all'altra gamba. Allo stesso modo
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
	var chain: int
	var before: Vector3
	var asked: Quaternion
	var written: Quaternion
	var spot: Vector3
	var speed: Vector3
	var goal: Vector3
	# Il pezzo sopra, da che parte sta il fuori (visto dal bacino, per la sciarpa dal petto), dove
	# comincia adesso; solo per il cappotto, i pezzi accanto e quanto distano da fermi.
	var above: Link
	var beside: Array[Link] = []
	var gaps: PackedFloat32Array = PackedFloat32Array()
	var length: float
	var out: Vector3
	var head: Vector3
	# Nello spazio dello scheletro: dove comincia rispetto al pezzo sopra, dove comincia e com'è girato.
	# Le ossa si leggono e si scrivono una volta a fotogramma: rileggerle a ogni passo costa troppo.
	var offset: Vector3
	var start: Vector3
	var root: Transform3D
	var turned: Quaternion
	# Solo in cima al cappotto: come l'ha lasciato la stoffa, visto da root (che non è proprio la vita, se il
	# busto si gira più di quanto la cintola lo segua).
	var kept: Quaternion
	# Dove comincia e com'è girato il pezzo sopra nel movimento: la sciarpa torna verso quella posa, il cappotto pende
	# da dov'è adesso il pezzo sopra.
	var posed: Quaternion
	var posed_start: Vector3

const CHAINS: int = 4
const LINKS: int = 4
## Quanti pezzi, dall'alto, sono cuciti fra loro dietro: sotto comincia lo spacco, se il vestito ce l'ha.
const SEWN: int = 2
const SCARF: Array[String] = ["tail0", "tail1", "tail2", "tail3", "short0", "short1"]
const LEGS: Array[String] = ["thighL", "shinL", "footL", "thighR", "shinR", "footR"]
const ARMS: Array[String] = ["armL", "foreL", "handL", "armR", "foreR", "handR"]
## Tallone e punta dello stivale, rispetto alla caviglia (come li fa tools/tamer_model.py).
const HEEL: Vector3 = Vector3(0.0, -0.045, -0.06)
const TOE: Vector3 = Vector3(0.0, -0.055, 0.14)
## La punta delle dita rispetto al polso, a sinistra; la schiena rispetto al petto: tre tratti in
## piedi, ai due lati e in mezzo (se no la sciarpa, portata di traverso, ci affonda in mezzo).
const FINGERS: Vector3 = Vector3(0.09, -0.12, 0.0)
const BACK_LOW: Vector3 = Vector3(0.17, -0.25, -0.05)
const BACK_HIGH: Vector3 = Vector3(0.14, 0.13, 0.0)
## Da che punto di un pezzo in giù il corpo lo spinge: più su è appeso, e spingerlo lo gonfierebbe.
const SHORTEST: float = 0.5
## Quanto sopra terra si posa la stoffa di chi è steso.
const FLOOR: float = 0.025
const STEP: float = 1.0 / 60.0

## Da che parte tira il peso: verso terra, o lungo il disegno del mostro che cavalca.
var down: Vector3 = Vector3.DOWN

# In sella le cosce sono alzate e larghe: la stoffa sta più lontana.
var _seated: bool = false
var _skeleton: Skeleton3D
var _config: TamerModelConfig
var _links: Array[Link] = []
var _seam: Array[Link] = []
var _sewn: int = SEWN
# Lo stesso, sotto SEWN, in un vestito senza spacco.
var _back: Array[Link] = []
var _legs: PackedInt32Array = PackedInt32Array()
var _arms: PackedInt32Array = PackedInt32Array()
var _hips: int
var _waist: int
var _chest: int
var _hips_pose: Transform3D
# La vita com'è girata adesso, e come la cintola la segue.
var _waist_pose: Transform3D
var _belt_pose: Transform3D
var _chest_pose: Transform3D
# Il corpo di adesso, a tratti (inizio e fine, nel mondo): gambe, braccia, schiena.
var _leg_bars: PackedVector3Array = PackedVector3Array()
# Le gambe adesso e nel fotogramma prima, viste da lui.
var _legs_now: PackedVector3Array = PackedVector3Array()
var _legs_was: PackedVector3Array = PackedVector3Array()
var _arm_bars: PackedVector3Array = PackedVector3Array()
var _back_bars: PackedVector3Array = PackedVector3Array()
# Quanto la stoffa sta lontana dal loro mezzo, a ogni capo.
var _leg_rooms: PackedFloat32Array = PackedFloat32Array()
var _arm_rooms: PackedFloat32Array = PackedFloat32Array()
var _back_rooms: PackedFloat32Array = PackedFloat32Array()
# Quanto la schiena sporge dai suoi tratti: con la mantellina è più grossa.
var _back_depth: float = 0.0
var _clock: float = 0.0
var _root: Transform3D
var _pace: Vector3 = Vector3.ZERO
var _fresh: bool = true


## closed_back = il vestito non ha lo spacco dietro: i due lati restano cuciti fino all'orlo.
func setup(skeleton: Skeleton3D, config: TamerModelConfig, body: MeshInstance3D, closed_back: bool = false) -> void:
	_sewn = LINKS if closed_back else SEWN
	_skeleton = skeleton
	_config = config
	_hips = skeleton.find_bone("hips")
	_waist = skeleton.find_bone("spine")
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
	_legs_now.resize(12)
	_arm_bars.resize(12)
	_back_bars.resize(6)
	_back_depth = _measure_back(body)
	_size_legs()
	_arm_rooms.resize(12)
	_arm_rooms.fill(config.arm_radius)
	_back_rooms.resize(6)
	_back_rooms.fill(_back_depth + config.back_gap)


# Quanto la stoffa sta lontana dalle gambe.
func _size_legs() -> void:
	_leg_rooms.resize(12)
	_leg_rooms.fill(_config.leg_radius)
	if _sewn > SEWN:
		# Dal ginocchio in giù: lo spacco non c'è, e la gamba tira tutta la stoffa.
		for k: int in [2, 3, 4, 5, 8, 9, 10, 11]:
			_leg_rooms[k] += _config.closed_room
	_leg_rooms[0] = _config.hip_radius
	_leg_rooms[6] = _config.hip_radius
	if _seated:
		for k: int in 12:
			_leg_rooms[k] += _config.seated_hip_room if k % 6 == 0 else _config.seated_room


## In sella, o di nuovo a piedi.
func seat(seated: bool) -> void:
	_seated = seated
	_size_legs()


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
	var moved: Vector3 = root.origin - _root.origin
	if _fresh:
		_root = root
		_pace = Vector3.ZERO
		moved = Vector3.ZERO
	elif moved.length() > _config.cloth_jump:
		_root = Transform3D(_root.basis, root.origin)
		for link: Link in _links:
			link.spot += moved
			link.goal += moved
		moved = Vector3.ZERO
	if not _fresh:
		_go_with(root, moved / step)
	_read()
	_find_legs()
	# In un fotogramma la gamba in corsa e lui che si volta fanno molta strada: li si porta avanti a
	# pezzi, se no passerebbero dall'altra parte della stoffa senza toccarla.
	var starts: PackedVector3Array = _legs_now if _fresh else _legs_was
	_legs_was = _legs_now.duplicate()
	var rounds: int = clampi(ceili(step / STEP) * _config.cloth_steps, 1, 8)
	for round_index: int in rounds:
		var share: float = (round_index + 1.0) / rounds
		var here: Transform3D = _root.interpolate_with(root, share) if share < 1.0 else root
		for k: int in _leg_bars.size():
			_leg_bars[k] = here * starts[k].lerp(_legs_was[k], share)
		_find_trunk(here)
		_clock += step / rounds
		_settle(here, here.affine_inverse(), step / rounds, going)
	_write()
	_root = root
	_fresh = false


## Quanto la punta di un osso è spostata da dove la vuole il movimento, nel mondo (per le prove).
func pull_of(id: String) -> Vector3:
	var bone: int = _skeleton.find_bone(id)
	for link: Link in _links:
		if link.bone == bone:
			var parent: Transform3D = link.root if link.above == null else _skeleton.get_bone_global_pose(link.parent)
			var pose: Transform3D = parent * Transform3D(Basis(link.asked), link.offset)
			return link.spot - _skeleton.global_transform * (pose * link.tip)
	return Vector3.ZERO


func _add(id: String, scarf: bool) -> void:
	var link: Link = Link.new()
	link.bone = _skeleton.find_bone(id)
	link.parent = _skeleton.get_bone_parent(link.bone)
	link.scarf = scarf
	link.side = -1.0 if id.begins_with("coatR") else 1.0
	link.depth = id.right(1).to_int()
	link.chain = 0 if scarf else id.substr(5, 1).to_int()
	var kids: PackedInt32Array = _skeleton.get_bone_children(link.bone)
	# L'ultimo osso di una falda è lungo quanto quello prima.
	link.tip = _skeleton.get_bone_rest(kids[0] if not kids.is_empty() else link.bone).origin
	link.asked = _skeleton.get_bone_pose_rotation(link.bone)
	link.written = Quaternion(0.0, 0.0, 0.0, 0.0)
	link.length = link.tip.length()
	link.offset = _skeleton.get_bone_rest(link.bone).origin
	if link.depth > 0:
		link.above = _links[-1]
	if scarf:
		link.out = Vector3.FORWARD
	else:
		var tip: Vector3 = _rest_tip(link)
		link.out = Vector3(tip.x, 0.0, tip.z).normalized()
		if link.chain > 0:
			_tie(link, _links[_links.size() - LINKS])
		if link.side < 0.0 and link.chain == CHAINS - 1 and link.depth < _sewn:
			_tie(link, _links[_links.size() - LINKS * CHAINS])
			if link.depth < SEWN:
				_seam.append(link)
			else:
				_back.append(link)
	_links.append(link)


func _tie(link: Link, other: Link) -> void:
	link.beside.append(other)
	link.gaps.append(_rest_tip(link).distance_to(_rest_tip(other)))


# Quanto quello che ha addosso all'altezza delle scapole sporge dai tratti della schiena, dal modello: contato
# dal tratto alla stessa quota, perché è inclinato.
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
				depth = maxf(depth, lerpf(BACK_LOW.z, BACK_HIGH.z, inverse_lerp(BACK_LOW.y, BACK_HIGH.y, spot.y)) - spot.z)
	return depth


func _rest_tip(link: Link) -> Vector3:
	return _skeleton.get_bone_global_rest(link.bone) * link.tip


# Quando si volta o cambia velocità di scatto il cappotto in parte va subito con lui: se restasse tutto
# indietro, le gambe gli passerebbero attraverso.
func _go_with(root: Transform3D, pace: Vector3) -> void:
	var turn: Quaternion = (root.basis.orthonormalized() * _root.basis.orthonormalized().inverse()).get_rotation_quaternion()
	turn = Quaternion.IDENTITY.slerp(turn, _config.coat_carry)
	var jolt: Vector3 = (pace - _pace) * _config.coat_carry
	_pace = pace
	for link: Link in _links:
		if not link.scarf:
			link.spot = _root.origin + turn * (link.spot - _root.origin)
			link.goal = _root.origin + turn * (link.goal - _root.origin)
			link.speed = turn * link.speed + jolt


# Com'è girato il corpo adesso, e la stoffa attaccata al corpo come l'ha lasciata il fotogramma prima.
func _read() -> void:
	_hips_pose = _skeleton.get_bone_global_pose(_hips)
	_chest_pose = _skeleton.get_bone_global_pose(_chest)
	_waist_pose = _skeleton.get_bone_global_pose(_waist)
	_belt_pose = _belted(_waist_pose)
	for link: Link in _links:
		if link.above == null:
			link.root = _belt_pose if link.parent == _waist else _skeleton.get_bone_global_pose(link.parent)
		_place(link)
		link.posed = link.above.posed * link.above.asked if link.above != null else _turn_above(link)
		link.posed_start = link.above.posed_start + link.posed * link.offset if link.above != null else link.start
		link.turned = _turn_above(link) * (link.asked if _fresh else link.kept)


func _write() -> void:
	# Le ossa in cima sono figlie della vita: quello che la cintola non la segue lo si scrive lì.
	var loose: Transform3D = _waist_pose.affine_inverse() * _belt_pose
	var turn: Quaternion = loose.basis.get_rotation_quaternion()
	for link: Link in _links:
		link.kept = (_turn_above(link).inverse() * link.turned).normalized()
		if link.above == null and link.parent == _waist:
			_skeleton.set_bone_pose_rotation(link.bone, (turn * link.kept).normalized())
			_skeleton.set_bone_pose_position(link.bone, loose * link.offset)
		else:
			_skeleton.set_bone_pose_rotation(link.bone, link.kept)
		link.written = _skeleton.get_bone_pose_rotation(link.bone)


# La vita, girata rispetto al bacino al più di coat_twist: piegarsi si piega con lei.
func _belted(waist: Transform3D) -> Transform3D:
	var bend: Quaternion = _hips_pose.basis.get_rotation_quaternion().inverse() * waist.basis.get_rotation_quaternion()
	var twist: float = wrapf(2.0 * atan2(bend.y, bend.w), -PI, PI)
	var most: float = deg_to_rad(_config.coat_twist)
	if absf(twist) <= most:
		return waist
	var turned: Quaternion = bend * Quaternion(Vector3.UP, clampf(twist, -most, most) - twist)
	return Transform3D(Basis(_hips_pose.basis.get_rotation_quaternion() * turned), waist.origin)


func _turn_above(link: Link) -> Quaternion:
	return link.above.turned if link.above != null else link.root.basis.get_rotation_quaternion()


func _place(link: Link) -> void:
	link.start = link.above.start + link.above.turned * link.offset if link.above != null else link.root * link.offset


func _settle(root: Transform3D, back: Transform3D, step: float, going: float) -> void:
	# Prima ogni pezzo va dove lo portano molla, aria e peso; poi il corpo lo spinge fuori.
	var size: float = root.basis.y.length()
	var hips: Basis = root.basis.orthonormalized() * _hips_pose.basis.orthonormalized()
	for link: Link in _links:
		_place(link)
		link.head = root * (link.posed_start if link.scarf else link.start)
		link.before = link.spot
		var push: Vector3 = _wind(link, root.basis, going) * _config.scarf_air if link.scarf else _weight(link, hips * link.out, going) * size
		_pull(link, link.head + root.basis * ((link.posed if link.scarf else _turn_above(link)) * (link.asked * link.tip)), push, step)
	_push_out(root)
	for link: Link in _links:
		if not link.scarf:
			# Un colpo o uno scatto non lo fanno volare come un tutù: rispetto a lui ha una velocità massima.
			link.speed = _pace + ((link.spot - link.before) / step - _pace).limit_length(_config.coat_fastest * size)
		_place(link)
		var asked: Quaternion = _turn_above(link) * link.asked
		var here: Vector3 = (back * link.spot - link.start).normalized()
		link.turned = (Quaternion((asked * link.tip).normalized(), here) * asked).normalized()


func _pull(link: Link, goal: Vector3, push: Vector3, step: float) -> void:
	if _fresh:
		link.spot = goal
		link.speed = Vector3.ZERO
		link.goal = goal
		return
	var stiff: float = _config.scarf_stiffness if link.scarf else _config.coat_stiffness * pow(_config.coat_soft, link.depth)
	var air: float = _config.scarf_air if link.scarf else _config.coat_air
	var calm: float = _config.scarf_damping if link.scarf else _config.coat_damping
	var carried: Vector3 = (goal - link.goal) / step
	link.goal = goal
	var before: Vector3 = link.spot
	# Molla e aria messe tutte e due "alla fine del passo": non esplode mai, nemmeno a scatti.
	link.speed = (link.speed + ((goal - link.spot) * stiff + push + carried * calm) * step) / (1.0 + (air + calm) * step + stiff * step * step)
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


# Il cappotto pesa, e correndo l'aria lo gonfia a onde che scendono verso l'orlo.
func _weight(link: Link, out: Vector3, going: float) -> Vector3:
	var gust: float = 0.6 + 0.4 * sin(_clock * 1.7) * sin(_clock * 0.6 + 1.0)
	var wave: float = sin(_clock * _config.flap_speed - link.depth * 1.3 + link.chain * 0.9 + link.side * 0.8)
	return down * _config.coat_weight + _config.wind * gust * _config.coat_air + out * wave * going * _config.coat_flap


# La sciarpa: un filo di vento sempre, a folate; correndo, sbatte.
func _wind(link: Link, basis: Basis, going: float) -> Vector3:
	var gust: float = 0.6 + 0.4 * sin(_clock * 1.7) * sin(_clock * 0.6 + 1.0)
	var wave: float = sin(_clock * _config.flap_speed - link.depth * 1.1 + link.side * 0.7)
	var across: Vector3 = basis.x.normalized() * link.side * wave * 0.6 + Vector3.UP * sin(_clock * _config.flap_speed * 0.8 - link.depth * 1.1)
	return _config.wind * gust * (1.0 + 0.35 * wave) + across * going * _config.flap


# Le gambe, viste da lui.
func _find_legs() -> void:
	for side: int in 2:
		var knee: Vector3 = _skeleton.get_bone_global_pose(_legs[side * 3 + 1]).origin
		var foot: Transform3D = _skeleton.get_bone_global_pose(_legs[side * 3 + 2])
		_legs_now[side * 6] = _skeleton.get_bone_global_pose(_legs[side * 3]).origin
		_legs_now[side * 6 + 1] = knee
		_legs_now[side * 6 + 2] = knee
		_legs_now[side * 6 + 3] = foot.origin
		_legs_now[side * 6 + 4] = foot * HEEL
		_legs_now[side * 6 + 5] = foot * TOE


# Braccia e schiena, nel mondo.
func _find_trunk(root: Transform3D) -> void:
	var chest: Transform3D = root * _chest_pose
	for side: int in 2:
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
	_back_bars[4] = chest * Vector3(0.0, BACK_LOW.y, BACK_LOW.z)
	_back_bars[5] = chest * Vector3(0.0, BACK_HIGH.y, BACK_HIGH.z)


# La stoffa fuori dal corpo: prima i pezzi in alto, poi quelli che ci pendono sotto.
func _push_out(root: Transform3D) -> void:
	var size: float = root.basis.y.length()
	var hips: Basis = root.basis.orthonormalized() * _hips_pose.basis.orthonormalized()
	var chest: Basis = root.basis.orthonormalized() * _chest_pose.basis.orthonormalized()
	for again: int in _config.coat_rounds + (0 if _back.is_empty() else _config.closed_rounds):
		# Prima la stoffa fra sé, poi il corpo: così l'ultima parola è sua.
		for link: Link in _links:
			for k: int in link.beside.size():
				# La stoffa non si allunga: chi è spinto si tira dietro chi ha accanto.
				var between: Vector3 = link.spot - link.beside[k].spot
				var most: float = link.gaps[k] * size * _config.coat_stretch
				var far: float = between.length()
				if far > most:
					var share: Vector3 = between * (0.5 * (far - most) / far)
					link.spot -= share
					link.beside[k].spot += share
		# Dietro, sopra lo spacco, i due lati sono una stoffa sola.
		for link: Link in _seam:
			var other: Link = link.beside[-1]
			link.spot = (link.spot + other.spot) * 0.5
			other.spot = link.spot
		# Senza spacco: il lato che la gamba spinge più indietro si porta dietro l'altro.
		for link: Link in _back:
			var other: Link = link.beside[-1]
			var ahead: float = (link.spot - other.spot).dot(hips.z) * _config.closed_drag
			if ahead > 0.0:
				link.spot -= hips.z * ahead
			else:
				other.spot += hips.z * ahead
		for link: Link in _links:
			var head: Vector3 = link.above.spot if link.above != null else link.head
			var spot: Vector3 = link.spot
			if link.scarf:
				if again == 0:
					spot = _off(_back_bars, _back_rooms, spot, head, chest * link.out, size, 0, 6)
					spot = _off(_arm_bars, _arm_rooms, spot, head, chest * link.out, size, 0, 12)
			else:
				var first: int = 6 if link.side < 0.0 and link.chain < CHAINS - 1 else 0
				var last: int = 6 if link.side > 0.0 and link.chain < CHAINS - 1 else 12
				# In sella le cosce la mandano sempre verso la groppa: davanti gliele coprirebbe.
				var out: Vector3 = hips * (Vector3(link.out.x, 0.0, -1.0).normalized() if _seated else link.out)
				spot = _off(_leg_bars, _leg_rooms, spot, head, out, size, first, last)
				# Un lembo non passa mai sotto di lui, dalla parte dell'altra gamba.
				spot += out * maxf(-_config.coat_inward * link.length * size - (spot - head).dot(out), 0.0)
			link.spot = head + (spot - head).normalized() * link.length * size
			if not _seated:
				_rest_on_ground(link, head, root.origin.y + FLOOR * size, chest * link.out if link.scarf else hips * link.out)


# Chi è steso o in ginocchio: la stoffa si posa a terra e si allarga, non ci passa attraverso.
func _rest_on_ground(link: Link, head: Vector3, floor_at: float, out: Vector3) -> void:
	if link.spot.y >= floor_at:
		return
	var long: float = link.spot.distance_to(head)
	var drop: float = minf(head.y - floor_at, long * 0.98)
	var side: Vector3 = Vector3(link.spot.x - head.x, 0.0, link.spot.z - head.z)
	if side.length_squared() < 0.0004:
		side += Vector3(out.x, 0.0, out.z) * 0.1
	link.spot = head + side.normalized() * sqrt(maxf(long * long - drop * drop, 0.0)) + Vector3.DOWN * drop


# Un pezzo fuori da quei tratti di corpo: prima la punta, poi, se il corpo lo tocca ancora più su (la
# coscia alzata), il punto dove i due si avvicinano di più. Toccato a metà, la punta si sposta di più.
func _off(bars: PackedVector3Array, rooms: PackedFloat32Array, tip: Vector3, head: Vector3, out: Vector3, size: float, first: int, last: int) -> Vector3:
	var spot: Vector3 = tip
	for k: int in range(first, last, 2):
		var from: Vector3 = bars[k]
		var to: Vector3 = bars[k + 1]
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(spot, from, to)
		# Lontano da tutto il pezzo, e dalla parte giusta: niente da spingere.
		if (spot - near).dot(out) > 0.0 and spot.distance_to(near) > maxf(rooms[k], rooms[k + 1]) * size + spot.distance_to(head) * (1.0 - SHORTEST):
			continue
		spot += _clear(spot, near, from, to, rooms[k] * size, rooms[k + 1] * size, out)
		var pair: PackedVector3Array = Geometry3D.get_closest_points_between_segments(head.lerp(spot, SHORTEST), spot, from, to)
		var push: Vector3 = _clear(pair[0], pair[1], from, to, rooms[k] * size, rooms[k + 1] * size, out)
		if push != Vector3.ZERO:
			spot += push * spot.distance_to(head) / maxf(pair[0].distance_to(head), 0.001)
	return spot


# Di quanto spostare un punto della stoffa perché stia fuori da un tratto di corpo; near = il punto del
# tratto più vicino, room_a e room_b = quanto starne lontani ai due capi.
func _clear(spot: Vector3, near: Vector3, from: Vector3, to: Vector3, room_a: float, room_b: float, out: Vector3) -> Vector3:
	var away: Vector3 = spot - near
	var room: float = maxf(room_a, room_b)
	var inside: float = away.dot(out)
	if inside > -room and away.length_squared() >= room * room:
		return Vector3.ZERO
	if room_a != room_b:
		room = lerpf(room_a, room_b, near.distance_to(from) / maxf(from.distance_to(to), 0.001))
	# Sempre dalla parte di fuori: se il corpo l'ha già passata, la riporta indietro.
	if inside < 0.0:
		away -= out * inside
	if away.length_squared() >= room * room:
		return Vector3.ZERO
	away += out * 0.02 * room
	return near + away.normalized() * room - spot
