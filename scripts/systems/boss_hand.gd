class_name BossHand
extends Node3D
## Una mano sola de L'ultimo domatore, ritta fuori da terra: il suo corpo (BossModel) con un braccio solo, girato
## in su. Del resto non si disegna niente. Le dita si aprono e si chiudono; quanto è fuori, se pende e se è stata
## colpita glielo dice chi la usa (ZonesVisitView).

const ARM: String = "FR"
## Quanto del braccio resta fuori da terra, oltre alla mano (parte dell'avambraccio).
const SHOWN: float = 0.1
## Quanto la mano si piega sul polso verso chi guarda (gradi), e quanto pende l'avambraccio all'indietro.
const WRIST: float = 8.0
const LEAN: float = 9.0
## Come ondeggia da fuori: gradi, giri al secondo.
const SWAY: Vector2 = Vector2(5.0, 0.31)
## Quanto stringe: quant'è largo chi tiene (0-1), e quanto oltre la presa del duello si chiudono le dita.
const WIDE: float = 0.0
const TIGHT: float = 1.15
## Le dita aperte si tendono di tanti gradi oltre la posa di riposo.
const SPREAD: float = -4.0

var _model: BossModel
var _clock: float = 0.0
var _high: float = 1.0
# Le dita: l'osso, com'è aperta e com'è chiusa.
var _fingers: Array[Array] = []
var _bases: Transform3D = Transform3D.IDENTITY


## Prende il braccio da quel corpo, grande size volte il suo modello.
func wear(scene: PackedScene, size: float) -> void:
	_model = scene.instantiate() as BossModel
	_model.config = _model.config.duplicate()
	_model.config.size = size
	add_child(_model)
	_model.set_process(false)
	_model.quiet = true
	_model.cut_to(BossModel.IDLE)
	_model.advance(0.0)
	_cut()
	_raise()


func model() -> BossModel:
	return _model


## Quanto è alta fuori da terra, in unità.
func tall() -> float:
	return _high


## Dove sta il palmo, rispetto al punto da cui esce.
func palm() -> Vector3:
	return to_local(_model.palm(ARM))


## Un fotogramma: quanto è fuori (0-1), quanto è chiusa (0-1).
func show_at(up: float, closed: float, seconds: float) -> void:
	_clock += seconds
	visible = up > 0.0
	var sway: float = sin(_clock * TAU * SWAY.y) * SWAY.x
	_model.transform = Transform3D(Basis(Vector3.BACK, deg_to_rad(sway)), Vector3.UP * (up - 1.0) * (_high + 0.4)) * _bases
	var bones: Skeleton3D = _model.skeleton()
	for finger: Array in _fingers:
		# Aperta cerca: le dita si muovono una dopo l'altra.
		var feels: float = closed + (1.0 - closed) * 0.22 * (0.5 + 0.5 * sin(_clock * 3.1 + float(finger[3]) * 0.9))
		bones.set_bone_pose_rotation(finger[0], (finger[1] as Quaternion).slerp(finger[2], feels * TIGHT))


# Del modello resta solo quel braccio: gli altri triangoli non si disegnano.
func _cut() -> void:
	var bones: Skeleton3D = _model.skeleton()
	var kept: Dictionary[int, bool] = {}
	for k: int in bones.get_bone_count():
		var named: String = bones.get_bone_name(k)
		if named == "fore" + ARM or named == "hand" + ARM or named.begins_with("f" + ARM):
			kept[k] = true
	var mesh: ArrayMesh = _model.body().mesh as ArrayMesh
	var skin: Skin = _model.body().skin
	var out: ArrayMesh = ArrayMesh.new()
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var of: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var points: int = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var each: int = of.size() / points
		var mine: PackedByteArray = PackedByteArray()
		mine.resize(points)
		for v: int in points:
			var weight: float = 0.0
			for n: int in each:
				var bone: int = of[v * each + n]
				if skin != null:
					bone = skin.get_bind_bone(bone) if skin.get_bind_bone(bone) >= 0 else bones.find_bone(skin.get_bind_name(bone))
				if kept.has(bone):
					weight += weights[v * each + n]
			mine[v] = 1 if weight > 0.5 else 0
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var left: PackedInt32Array = PackedInt32Array()
		for t: int in range(0, index.size(), 3):
			if mine[index[t]] == 1 and mine[index[t + 1]] == 1 and mine[index[t + 2]] == 1:
				left.append_array(index.slice(t, t + 3))
		arrays[Mesh.ARRAY_INDEX] = left
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, mesh.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	_model.body().mesh = out


# Gira tutto perché l'avambraccio vada in su, e raddrizza la mano sul polso.
func _raise() -> void:
	var bones: Skeleton3D = _model.skeleton()
	var hand: int = bones.find_bone("hand" + ARM)
	var elbow: Vector3 = bones.get_bone_global_pose(bones.find_bone("fore" + ARM)).origin
	var wrist: Transform3D = bones.get_bone_global_pose(hand)
	var knuckles: Vector3 = bones.get_bone_global_pose(bones.find_bone("f%s1a" % ARM)).origin - wrist.origin
	var along: Vector3 = (wrist.origin - elbow).normalized()
	var across: Vector3 = along.cross(knuckles).normalized()
	# La mano prosegue l'avambraccio, piegata appena dalla parte del palmo.
	var straight: Basis = Basis(across, -knuckles.angle_to(along) - deg_to_rad(WRIST))
	var parent: Basis = bones.get_bone_global_pose(bones.get_bone_parent(hand)).basis.orthonormalized()
	bones.set_bone_pose_rotation(hand, (parent.inverse() * straight * wrist.basis.orthonormalized()).get_rotation_quaternion())
	# Il palmo guarda verso chi guarda (+z): dalla parte opposta a dov'erano le nocche prima che si raddrizzasse.
	var front: Vector3 = (along * knuckles.dot(along) - knuckles).normalized()
	var turn: Basis = Basis(Vector3.RIGHT, deg_to_rad(-LEAN)) * Basis(along.cross(front), along, front).transposed()
	var size: float = _model.config.size
	var fore: float = elbow.distance_to(wrist.origin)
	_bases = Transform3D(turn.scaled(Vector3.ONE * size), -(turn * wrist.origin) * size + Vector3.UP * fore * SHOWN * size)
	_high = (fore * SHOWN + knuckles.length() * 2.3) * size
	var closed: Dictionary[String, Quaternion] = _model.fist(ARM, WIDE)
	for bone: String in closed:
		var k: int = bones.find_bone(bone)
		var at: int = bone.substr(3, 1).to_int()
		var open: Quaternion = bones.get_bone_pose_rotation(k)
		if bone.ends_with("b"):
			open = open.slerp(closed[bone], deg_to_rad(SPREAD))
		_fingers.append([k, open, closed[bone], at])
	show_at(0.0, 0.0, 0.0)
