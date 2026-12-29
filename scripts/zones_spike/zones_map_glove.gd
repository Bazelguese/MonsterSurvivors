class_name ZonesMapGlove
extends RefCounted
## Il puntatore della mappa: la mano destra del domatore che indica, coi guanti che ha addosso. La mano la sforna
## il forno dei pezzi, con le stesse dita, artigli o radici (GearPieceData.pointing); bracciale e manica sono quelli
## del modello vero, tagliati al polsino e chiusi dietro.
## Il braccio va verso +z, il dorso guarda in su, l'origine è la punta dell'indice. Lo usa ZonesMapHand.
## Misure: data/config/zones_map.tres, "Mano".

const CONFIG: ZonesMapConfig = preload("res://data/config/zones_map.tres")

## Un vertice steso, col polso nell'origine, nelle misure del modello.
class Knot:
	var at: Vector3
	var normal: Vector3
	var spot: Vector2

## Tre vertici per triangolo.
var _corners: Array[Knot] = []
## Il bordo del taglio, a coppie.
var _rim: Array[Knot] = []
var _tool: SurfaceTool = SurfaceTool.new()
var _tip: Vector3 = Vector3.ZERO


static func of(model: TamerModel) -> ArrayMesh:
	return ZonesMapGlove.new()._build(model)


func _build(model: TamerModel) -> ArrayMesh:
	var body: MeshInstance3D = model.body()
	var skeleton: Skeleton3D = body.get_node(body.skeleton) as Skeleton3D
	var wrist: Vector3 = skeleton.get_bone_global_rest(skeleton.find_bone("handR")).origin
	var elbow: Vector3 = skeleton.get_bone_global_rest(skeleton.find_bone("foreR")).origin
	# Lungo il braccio +z; il pollice, che nel modello sta davanti, a sinistra.
	var along: Vector3 = wrist.direction_to(elbow)
	var ahead: Vector3 = Vector3.FORWARD
	var lay: Transform3D = Transform3D(Basis(ahead, along.cross(ahead), along).transposed(), Vector3.ZERO).translated_local(-wrist)
	var hand: Array = GearOutfit.pointing(model.worn())
	_take(hand, lay, PackedInt32Array(range((hand[Mesh.ARRAY_INDEX] as PackedInt32Array).size())))
	_tip = _corners[0].at
	for knot: Knot in _corners:
		_tip = knot.at if knot.at.z < _tip.z else _tip
	var arrays: Array = body.mesh.surface_get_arrays(0)
	_take(arrays, lay, _forearm(arrays, body.skin, skeleton))
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in range(0, _corners.size(), 3):
		_add([_corners[k], _corners[k + 1], _corners[k + 2]])
	_close()
	return _tool.commit()


# Aggiunge dei triangoli, stesi: corners = quali posti dell'indice, a tre a tre.
func _take(arrays: Array, lay: Transform3D, corners: PackedInt32Array) -> void:
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for k: int in corners:
		var corner: Knot = Knot.new()
		corner.at = lay * (arrays[Mesh.ARRAY_VERTEX][index[k]] as Vector3)
		corner.normal = lay.basis * (arrays[Mesh.ARRAY_NORMAL][index[k]] as Vector3)
		corner.spot = arrays[Mesh.ARRAY_TEX_UV][index[k]]
		_corners.append(corner)


# I triangoli di quello che ha sull'avambraccio destro: almeno un angolo è suo, gli altri al più della mano.
func _forearm(arrays: Array, skin: Skin, skeleton: Skeleton3D) -> PackedInt32Array:
	var part_of: Dictionary[int, int] = {}
	for k: int in skin.get_bind_count():
		var called: String = skin.get_bind_name(k)
		if called.is_empty():
			called = skeleton.get_bone_name(skin.get_bind_bone(k))
		var part: int = ["handR", "foreR"].find(called)
		if part >= 0:
			part_of[k] = part
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var each: int = bones.size() / (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var out: PackedInt32Array = PackedInt32Array()
	for k: int in range(0, index.size(), 3):
		var parts: Array = range(3).map(func(n: int) -> int: return _strongest(bones, weights, index[k + n] * each, each, part_of))
		if parts.min() >= 0 and parts.max() == 1:
			out.append_array([k, k + 1, k + 2])
	return out


# La parte del braccio dell'osso che conta di più per quel vertice; -1 = non è del braccio.
static func _strongest(bones: PackedInt32Array, weights: PackedFloat32Array, from: int, each: int, part_of: Dictionary[int, int]) -> int:
	var best: int = from
	for k: int in range(from, from + each):
		if weights[k] > weights[best]:
			best = k
	return part_of.get(bones[best], -1)


# Un triangolo, tagliato al polsino; quello che passa per il taglio si ricorda, per chiuderlo.
func _add(corners: Array[Knot]) -> void:
	var kept: Array[Knot] = []
	var edge: Array[Knot] = []
	for n: int in 3:
		var here: Knot = corners[n]
		var next: Knot = corners[(n + 1) % 3]
		if here.at.z <= CONFIG.cuff:
			kept.append(here)
		if (here.at.z <= CONFIG.cuff) != (next.at.z <= CONFIG.cuff):
			var share: float = inverse_lerp(here.at.z, next.at.z, CONFIG.cuff)
			var cut: Knot = Knot.new()
			cut.at = here.at.lerp(next.at, share)
			cut.normal = here.normal.lerp(next.normal, share).normalized()
			cut.spot = here.spot.lerp(next.spot, share)
			kept.append(cut)
			edge.append(cut)
	if edge.size() == 2:
		_rim.append_array(edge)
	for n: int in range(1, kept.size() - 1):
		for knot: Knot in [kept[0], kept[n], kept[n + 1]] as Array[Knot]:
			_tool.set_normal(knot.normal)
			_tool.set_uv(knot.spot)
			_tool.add_vertex((knot.at - _tip) * CONFIG.hand_size)


# Il fondo del polsino: senza, da dietro si vedrebbe un guanto vuoto.
func _close() -> void:
	var middle: Vector3 = Vector3.ZERO
	for knot: Knot in _rim:
		middle += knot.at / _rim.size()
	for k: int in range(0, _rim.size(), 2):
		var one: Knot = _rim[k]
		var two: Knot = _rim[k + 1]
		if (one.at - middle).cross(two.at - middle).z > 0.0:
			one = two
			two = _rim[k]
		for spot: Array in [[middle, one.spot], [one.at, one.spot], [two.at, two.spot]]:
			_tool.set_normal(Vector3.BACK)
			_tool.set_uv(spot[1])
			_tool.add_vertex(((spot[0] as Vector3) - _tip) * CONFIG.hand_size)
