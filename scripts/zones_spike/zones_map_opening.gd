class_name ZonesMapOpening
extends Node3D
## Come si apre e si chiude il libro della mappa: stacco sul domatore che lo tiene, il libro che si
## apre, la camera che gli passa sopra la spalla e scende sulla pagina mentre i pop-up si alzano. Il corpo
## si tira indietro, ma la sinistra resta sotto il libro dal primo all'ultimo istante; la destra lo lascia,
## ed ecco il puntatore. Muove libro, camera, mano e domatore; a che punto è lo sa solo lui. Va col tempo vero.
## Numeri: data/config/zones_map.tres, "Apertura".

enum Phase { SHUT, OPENING, OPEN, CLOSING }

const CONFIG: ZonesMapConfig = preload("res://data/config/zones_map.tres")
const BOOK: ZonesMapBookData = preload("res://data/zones_spike/map_book.tres")
## Dove finiscono le cose, in parti dell'apertura: da quando a quando.
const FOLD: Vector2 = Vector2(0.06, 0.62)
const POPS: Vector2 = Vector2(0.52, 0.97)
const LEAVES: Vector2 = Vector2(0.5, 0.86)
const NEAR: Vector2 = Vector2(0.5, 0.78)
const NO_HEAD: Vector2 = Vector2(0.76, 0.88)
const LETS_GO: Vector2 = Vector2(0.55, 0.85)
const HAND: Vector2 = Vector2(0.84, 1.0)
const LETTERS: Vector2 = Vector2(0.84, 1.0)
const ARMS: Dictionary[String, float] = {"L": 1.0, "R": -1.0}

var _book: ZonesMapBook
var _hand: ZonesMapHand
var _tamer: TamerModel
var _phase: Phase = Phase.SHUT
var _share: float = 0.0
var _seconds: float = 1.0
## Quante volte è stato aperto: dalla seconda in poi fa più in fretta.
var _times: int = 0
var _skeleton: Skeleton3D
## Le ossa di braccia e testa nella posa di partenza: da lì si allungano verso il libro.
var _rest: Dictionary[int, Transform3D] = {}
## Quanto ogni mano sta più in basso del solito, perché il suo guanto non buchi la pagina.
var _lower: Dictionary[String, float] = {"L": 0.0, "R": 0.0}
var _stays_lower: float = 0.0


func setup(book: ZonesMapBook, hand: ZonesMapHand, tamer_scene: PackedScene) -> void:
	_book = book
	_hand = hand
	_tamer = tamer_scene.instantiate() as TamerModel
	add_child(_tamer)
	_tamer.process_mode = Node.PROCESS_MODE_DISABLED
	_tamer.scale = Vector3.ONE * CONFIG.tamer_size
	_tamer.feet_light().visible = false
	# La sua ombra coprirebbe la pagina.
	_tamer.body().cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Con quello che ha scelto nel guardaroba.
func dress(look: TamerLook, tamer_class: ClassData) -> void:
	_tamer.wear_look(look, tamer_class)
	_tamer.shade(&"shadow_color", Color.TRANSPARENT)
	_tamer.face_now(Vector2.UP)
	_rest.clear()
	_hand.dress(_tamer)
	if _phase != Phase.SHUT:
		_pose_tamer()
		_show()


func open() -> void:
	_phase = Phase.OPENING
	_seconds = CONFIG.open_seconds if _times == 0 else CONFIG.again_seconds
	_times += 1
	_share = 0.0
	_pose_tamer()
	_show()


func close() -> void:
	if _phase == Phase.OPENING:
		hurry()
	_phase = Phase.CLOSING
	_share = 1.0
	_seconds = CONFIG.close_seconds


## Subito aperto: un tasto o un clic hanno saltato la scena.
func hurry() -> void:
	if _phase == Phase.OPENING:
		_share = 1.0
		_phase = Phase.OPEN
		_show()


func is_settled() -> bool:
	return _phase == Phase.OPEN


## Quanto si vedono nomi, colonna e comandi.
func lettering() -> float:
	return _part(LETTERS) if _phase != Phase.CLOSING else clampf(_share * 2.0 - 1.0, 0.0, 1.0)


func advance(delta: float) -> void:
	match _phase:
		Phase.OPENING:
			_share = minf(_share + delta / _seconds, 1.0)
			_show()
			if _share >= 1.0:
				_phase = Phase.OPEN
		Phase.CLOSING:
			_share = maxf(_share - delta / _seconds, 0.0)
			_show_closing()


## Per le prove: dov'è una mano del domatore, nel mondo del libro.
func highest(side: String) -> float:
	return _highest(side)


func wrist(side: String) -> Vector3:
	return _tamer.transform * _skeleton.transform * _skeleton.get_bone_global_pose(_skeleton.find_bone("hand" + side)).origin


# --- La scena --------------------------------------------------------------------------------------

func _show() -> void:
	var shut: float = CONFIG.shut_degrees * (1.0 - _part(FOLD))
	_book.fold(shut)
	_book.raise(_part(POPS, false))
	_hand.place(_part(HAND))
	_book.camera().transform = _eye()
	_book.camera().fov = lerpf(CONFIG.open_fov, CONFIG.fov, _eased(_share))
	_tamer.position = _standing() + CONFIG.tamer_leaves * _part(LEAVES)
	_tamer.fade_near(CONFIG.tamer_near * _part(NEAR))
	_hold_book(shut, _part(LEAVES), _part(LETS_GO))
	# Le tese più larghe arriverebbero ancora in fondo allo schermo.
	_skeleton.set_bone_pose_scale(_skeleton.find_bone("head"), Vector3.ONE * maxf(1.0 - _part(NO_HEAD), 0.001))


# Esc: i pop-up si abbassano, il libro si chiude, la mano se ne va; intanto torna la partita.
func _show_closing() -> void:
	_book.raise(clampf(_share * 1.8 - 0.8, 0.0, 1.0))
	_book.fold(CONFIG.shut_degrees * (1.0 - _eased(_share)))
	_hand.place(clampf(_share * 2.0 - 1.0, 0.0, 1.0))
	_book.camera().transform = CONFIG.view()
	_book.camera().fov = CONFIG.fov
	_hold_book(CONFIG.shut_degrees * (1.0 - _eased(_share)), 1.0, 1.0)


# Dove guarda la camera adesso: passa per i punti dei dati, e finisce sulla vista della mappa.
func _eye() -> Transform3D:
	if _share >= 1.0:
		return CONFIG.view()
	var last: Transform3D = CONFIG.view()
	var spots: PackedVector3Array = CONFIG.open_eyes.duplicate()
	spots.append(last.origin)
	var aims: PackedVector3Array = CONFIG.open_aims.duplicate()
	aims.append(Vector3(CONFIG.look_at.x, 0.0, CONFIG.look_at.y))
	var far: float = _eased(_share) * (spots.size() - 1)
	var from: Vector3 = _along(spots, far)
	return Transform3D(Basis.IDENTITY, from).looking_at(_along(aims, far))


static func _along(line: PackedVector3Array, far: float) -> Vector3:
	var k: int = mini(int(far), line.size() - 2)
	return line[k].cubic_interpolate(line[k + 1], line[maxi(k - 1, 0)], line[mini(k + 2, line.size() - 1)], far - k)


func _part(span: Vector2, soft: bool = true) -> float:
	var t: float = clampf(inverse_lerp(span.x, span.y, _share), 0.0, 1.0)
	return _eased(t) if soft else t


static func _eased(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


# --- Il domatore che lo tiene ------------------------------------------------------------------------

func _standing() -> Vector3:
	return Vector3(0.0, -CONFIG.book_held.y, CONFIG.book_held.z) * CONFIG.tamer_size


func _pose_tamer() -> void:
	if not _rest.is_empty():
		return
	_tamer.hold(TamerModel.IDLE, 0.0)
	_skeleton = _tamer.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for bone: String in ["head", "armL", "foreL", "handL", "armR", "foreR", "handR"]:
		_rest[_skeleton.find_bone(bone)] = _skeleton.get_bone_pose(_skeleton.find_bone(bone))
	# Tiene la testa bassa, sul libro.
	var head: int = _skeleton.find_bone("head")
	_skeleton.set_bone_pose_rotation(head, Quaternion(Vector3.RIGHT, deg_to_rad(CONFIG.head_bow)) * _rest[head].basis.get_rotation_quaternion())
	_lower = {"L": 0.0, "R": 0.0}
	_stays_lower = 0.0
	_tamer.position = _standing()
	_hold_book(0.0, 0.0, 0.0)
	for side: String in ARMS:
		_lower[side] = maxf(_highest(side) - CONFIG.grip_into.x, 0.0)
	_tamer.position = _standing() + CONFIG.tamer_leaves
	_hold_book(0.0, 1.0, 1.0)
	_stays_lower = maxf(_highest("L") - CONFIG.grip_into.y, 0.0)


# Il punto più alto di mano e polsino, sotto il libro e appena attorno.
func _highest(side: String) -> float:
	var body: MeshInstance3D = _tamer.body()
	var arrays: Array = body.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each: int = bones.size() / points.size()
	var to_book: Transform3D = _tamer.transform * _tamer.global_transform.affine_inverse() * _skeleton.global_transform
	var moves: Dictionary[int, Transform3D] = {}
	for k: int in body.skin.get_bind_count():
		var bone: int = _skeleton.find_bone(body.skin.get_bind_name(k)) if not body.skin.get_bind_name(k).is_empty() else body.skin.get_bind_bone(k)
		if _skeleton.get_bone_name(bone) in ["hand" + side, "fore" + side]:
			moves[k] = to_book * _skeleton.get_bone_global_pose(bone) * body.skin.get_bind_pose(k)
	var top: float = -INF
	for k: int in points.size():
		var best: int = k * each
		for n: int in range(k * each, k * each + each):
			if weights[n] > weights[best]:
				best = n
		if moves.has(bones[best]):
			var at: Vector3 = moves[bones[best]] * points[k]
			if absf(at.x) < BOOK.size.x * 0.5 + 0.5 and absf(at.z) < BOOK.size.y * 0.5 + 0.5:
				top = maxf(top, at.y)
	return top


# Le mani sotto le due copertine, dovunque siano: il palmo le regge, le dita vanno in avanti e verso il dorso.
# Mentre il corpo si tira indietro la sinistra resta lì, e la destra si abbassa. back e gone dicono di quanto.
func _hold_book(shut: float, back: float, gone: float) -> void:
	var turn: float = deg_to_rad(shut)
	var out: Vector2 = Vector2.from_angle(turn)
	var under: Vector2 = out.rotated(-PI * 0.5)
	for side: String in ARMS:
		var held: Vector3 = Vector3(lerpf(CONFIG.grip.y, CONFIG.grip.x, shut / CONFIG.shut_degrees), CONFIG.grip.z + _lower[side], CONFIG.grip.w)
		if side == "L":
			held = held.lerp(CONFIG.left_stays + Vector3.UP * _stays_lower, back)
		var at: Vector2 = out * held.x + under * (held.y + BOOK.fold)
		var hand: Vector3 = Vector3(at.x * ARMS[side], at.y + BOOK.fold, -held.z)
		if side == "R":
			hand += Vector3(-CONFIG.right_leaves.x, CONFIG.right_leaves.y, -CONFIG.right_leaves.z) * gone
		# Il domatore guarda verso -z: nelle sue misure x e z sono al contrario.
		var moved: Vector3 = CONFIG.tamer_leaves * back * Vector3(-1.0, 1.0, -1.0)
		_reach(side, CONFIG.book_held + (hand - moved) / CONFIG.tamer_size)
		# Un po' in fuori: le dita sono curve, e dritte bucherebbero la pagina.
		var away: Vector2 = -out * 0.55 + under * CONFIG.grip_open
		var fingers: Vector3 = Vector3(away.x * ARMS[side], away.y, 0.8)
		_turn_hand(side, fingers.normalized(), Vector3(-under.x * ARMS[side], -under.y, 0.0))


# La mano con le dita in quel verso e il palmo dall'altra parte del secondo.
func _turn_hand(side: String, fingers: Vector3, palm: Vector3) -> void:
	var wrist: int = _skeleton.find_bone("hand" + side)
	var rest: Transform3D = _skeleton.get_bone_global_rest(wrist)
	var was: Vector3 = _skeleton.get_bone_global_rest(_skeleton.find_bone("fore" + side)).origin.direction_to(rest.origin)
	var was_palm: Vector3 = was.cross(Vector3.BACK).normalized() * ARMS[side]
	var turn: Basis = Basis(fingers, palm, fingers.cross(palm)) * Basis(was, was_palm, was.cross(was_palm)).inverse()
	_skeleton.set_bone_global_pose(wrist, Transform3D(turn * rest.basis, _skeleton.get_bone_global_pose(wrist).origin))


# Un braccio in due pezzi che arriva lì col polso, il gomito in basso e in fuori.
func _reach(side: String, hand: Vector3) -> void:
	var upper: int = _skeleton.find_bone("arm" + side)
	var lower: int = _skeleton.find_bone("fore" + side)
	var wrist: int = _skeleton.find_bone("hand" + side)
	for bone: int in [upper, lower]:
		_skeleton.set_bone_pose_rotation(bone, _rest[bone].basis.get_rotation_quaternion())
	var shoulder: Vector3 = _skeleton.get_bone_global_pose(upper).origin
	var elbow: Vector3 = _skeleton.get_bone_global_pose(lower).origin
	var first: float = shoulder.distance_to(elbow)
	var second: float = elbow.distance_to(_skeleton.get_bone_global_pose(wrist).origin)
	var far: float = clampf(shoulder.distance_to(hand), absf(first - second) + 0.01, (first + second) * 0.99)
	var way: Vector3 = shoulder.direction_to(hand)
	var along: float = (first * first + far * far - second * second) / (2.0 * far)
	var aside: Vector3 = Vector3(0.6 * ARMS[side], -1.0, -0.2).slide(way).normalized()
	_aim_bone(upper, lower, shoulder + way * along + aside * sqrt(maxf(first * first - along * along, 0.0)))
	_aim_bone(lower, wrist, shoulder + way * far)


func _aim_bone(bone: int, next: int, at: Vector3) -> void:
	var pose: Transform3D = _skeleton.get_bone_global_pose(bone)
	var now: Vector3 = pose.origin.direction_to(_skeleton.get_bone_global_pose(next).origin)
	_skeleton.set_bone_global_pose(bone, Transform3D(Basis(Quaternion(now, pose.origin.direction_to(at))) * pose.basis, pose.origin))
