class_name WardrobeFraming
extends RefCounted
## Il soggetto al centro (Davide, 2026-12-29: "la telecamera non sembra inquadrare bene la parte soggetto"): dato
## quello che il domatore ha addosso e il posto che si sceglie, dice dove guardare e quanto stringere perché quel
## pezzo stia intero, grande e in mezzo allo spazio lasciato libero dalle scritte. Da dove si guarda e in che posa
## lo dicono i dati (WardrobeShot). Solo conti: la posa si legge dal movimento, senza aspettare che lui ci arrivi.

const FRAME: Vector2 = HubFilm.FRAME
const TRIES: int = 8
## Per i conti bastano i punti più sporgenti, cercati in tante direzioni quante queste.
const WAYS: int = 16
## Quanto conta un osso perché un punto sia suo.
const OWNED: float = 0.5
## Da fermo respira e dondola: si guarda in questi momenti del movimento, così resta in mezzo in tutti.
const MOMENTS: Array[float] = [0.0, 0.33, 0.67]
const WITH_FACE: Array[int] = [1, 2]


## L'inquadratura di questa lama (0 = tutto, poi i posti) col soggetto al suo posto.
static func fitted(shot: WardrobeShot, row: int, worn: Array[GearPieceData], tamer: TamerModel, room: Rect2) -> WardrobeShot:
	var gaze: float = rad_to_deg(atan2(shot.eye_from.x, shot.eye_from.z)) - shot.turn
	var points: PackedVector3Array = PackedVector3Array()
	for share: float in MOMENTS if row > 0 else MOMENTS.slice(0, 1):
		points.append_array(subject(row, worn, tamer, shot.pose, shot.turn, gaze, share))
	var out: WardrobeShot = shot.duplicate() as WardrobeShot
	var from: Array = _aimed(points, shot.eye_from, shot, room)
	var to: Array = _aimed(points, shot.eye_to, shot, room)
	out.look_from = from[0]
	out.fov_from = from[1]
	out.look_to = to[0]
	out.fov_to = to[1]
	return out


## I punti di quello che si guarda, contati dai piedi del domatore: tutta la figura, o un pezzo solo. Con testa e
## spalle c'è sempre anche il viso: a capo scoperto è tutto quello che c'è, e sopra le spalle non va tagliato.
## gaze = di quanti gradi la testa è voltata rispetto a lui, perché guarda chi lo guarda (NAN = com'è nella posa).
static func subject(row: int, worn: Array[GearPieceData], tamer: TamerModel, pose: StringName, turn: float, gaze: float = NAN, share: float = 0.0) -> PackedVector3Array:
	var bones: Array[Transform3D] = tamer.posed(pose, share)
	if not is_nan(gaze):
		var neck: int = tamer.skeleton().find_bone("head")
		var rest: Vector3 = tamer.skeleton().get_bone_global_rest(neck).origin
		var ahead: Basis = Basis(Vector3.UP, deg_to_rad(gaze)).scaled(bones[neck].basis.get_scale())
		bones[neck] = Transform3D(ahead, bones[neck] * rest - ahead * rest)
	var way: Basis = Basis(Vector3.UP, deg_to_rad(turn))
	var out: PackedVector3Array = PackedVector3Array()
	for layer: int in worn.size():
		if worn[layer] == null or (row > 0 and layer != row + 1 and not (row in WITH_FACE and layer == 0)):
			continue
		var head: int = tamer.skeleton().find_bone("head") if row in WITH_FACE and layer == 0 else -1
		out.append_array(_placed(GearOutfit.shape_of(worn, layer), bones, way, head))
	return out


# Una parte nella sua posa; only = solo i punti di quell'osso (-1 = tutti).
static func _placed(shape: Array, bones: Array[Transform3D], way: Basis, only: int) -> PackedVector3Array:
	var points: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = shape[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = shape[Mesh.ARRAY_WEIGHTS]
	var each: int = ids.size() / maxi(points.size(), 1)
	var out: PackedVector3Array = PackedVector3Array()
	for k: int in points.size():
		var at: Vector3 = Vector3.ZERO
		var owned: float = 0.0
		for j: int in range(k * each, (k + 1) * each):
			if weights[j] > 0.0:
				at += bones[ids[j]] * points[k] * weights[j]
				owned += weights[j] if ids[j] == only else 0.0
		if only < 0 or owned > OWNED:
			out.append(way * at)
	return out


# Dove guardare e con che lente, da qui: [punto, gradi].
static func _aimed(points: PackedVector3Array, eye: Vector3, shot: WardrobeShot, room: Rect2) -> Array:
	var middle: Vector3 = Vector3.ZERO
	for at: Vector3 in points:
		middle += at / points.size()
	var to: Vector3 = middle - eye
	var yaw: float = atan2(-to.x, -to.z)
	var pitch: float = atan2(to.y, Vector2(to.x, to.z).length())
	var kept: PackedVector3Array = _outermost(points, eye, Basis.from_euler(Vector3(pitch, yaw, 0.0)))
	var half: Vector2 = room.size * 0.5 * shot.fill
	var aside: Vector2 = (room.get_center() - FRAME * 0.5) * Vector2(1.0, -1.0)
	var lens: float = 1.0
	for n: int in TRIES:
		var box: Rect2 = seen_box(kept, eye, Basis.from_euler(Vector3(pitch, yaw, 0.0)))
		var unit: float = FRAME.y * 0.5
		lens = maxf(box.size.x * 0.5 * unit / half.x, box.size.y * 0.5 * unit / half.y)
		lens = clampf(lens, tan(deg_to_rad(shot.narrowest) * 0.5), tan(deg_to_rad(shot.widest) * 0.5))
		var wanted: Vector2 = aside / unit * lens
		var is_at: Vector2 = box.get_center()
		yaw += atan(wanted.x) - atan(is_at.x)
		pitch -= atan(wanted.y) - atan(is_at.y)
	return [eye - Basis.from_euler(Vector3(pitch, yaw, 0.0)).z * 3.0, rad_to_deg(2.0 * atan(lens))]


## Lo spazio che i punti occupano visti da lì (tangenti: destra e in alto positivi).
static func seen_box(points: PackedVector3Array, eye: Vector3, look: Basis) -> Rect2:
	var back: Basis = look.inverse()
	var low: Vector2 = Vector2.INF
	var top: Vector2 = -Vector2.INF
	for at: Vector3 in points:
		var here: Vector3 = back * (at - eye)
		var flat: Vector2 = Vector2(here.x, here.y) / maxf(-here.z, 0.05)
		low = low.min(flat)
		top = top.max(flat)
	return Rect2(low, top - low)


static func _outermost(points: PackedVector3Array, eye: Vector3, look: Basis) -> PackedVector3Array:
	var back: Basis = look.inverse()
	var flats: PackedVector2Array = PackedVector2Array()
	for at: Vector3 in points:
		var here: Vector3 = back * (at - eye)
		flats.append(Vector2(here.x, here.y) / maxf(-here.z, 0.05))
	var out: PackedVector3Array = PackedVector3Array()
	for n: int in WAYS:
		var way: Vector2 = Vector2.from_angle(TAU * n / WAYS)
		var best: int = 0
		for k: int in flats.size():
			if flats[k].dot(way) > flats[best].dot(way):
				best = k
		out.append(points[best])
	return out
