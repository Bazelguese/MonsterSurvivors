class_name GearOutfit
extends RefCounted
## Monta addosso al domatore i pezzi di equipaggiamento (GearPieceData): corpo base, sciarpa e un pezzo per posto
## diventano una figura sola con un foglio di tessuto solo, come fa TamerOutfit coi set interi. Di ogni pezzo si
## prendono solo le parti che vanno coi vicini che ha: quali sono lo dicono i dati, qui non c'è nessuna regola.

const ARRAYS: Array[int] = [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]
## Il foglio intero, a caselle: il corpo ne prende due, la sciarpa e i cinque posti una.
const CELL: int = 512
const GRID: Vector2i = Vector2i(4, 2)

# Le forme già lette, per pezzo: cambiarsi non deve rileggere i modelli.
static var _read: Dictionary[GearPieceData, Array] = {}
# Figure e fogli già montati, finché qualcuno li ha addosso: partita, pausa, mappa e bivacco vestono lo stesso
# domatore, e montarlo una volta basta.
static var _made: Dictionary[String, WeakRef] = {}


## Il corpo e quello che ha addosso, nell'ordine delle caselle: corpo, sciarpa, poi i posti (null = niente).
static func layers(wardrobe: GearWardrobeData, pieces: Array[GearPieceData]) -> Array[GearPieceData]:
	var out: Array[GearPieceData] = [wardrobe.body, wardrobe.scarf]
	for slot: int in GearPieceData.Slot.size():
		var here: Array[GearPieceData] = pieces.filter(func(one: GearPieceData) -> bool: return one != null and one.slot == slot)
		out.append(here[0] if not here.is_empty() else null)
	return out


## Il foglio di tessuto di tutta la figura.
static func sheet(worn: Array[GearPieceData], scarf: Texture2D) -> Texture2D:
	return _once(_name_of(worn) + scarf.resource_path, _sew.bind(worn, scarf)) as Texture2D


## La figura intera, da mettere addosso al corpo, che ha già le ossa.
static func figure(worn: Array[GearPieceData]) -> ArrayMesh:
	return _once(_name_of(worn), _build.bind(worn)) as ArrayMesh


## Legge le forme di un pezzo prima che servano: la prima volta è la parte lenta.
static func prepare(piece: GearPieceData) -> void:
	_shape(piece)


## Le parti che si vedono di una casella sola (l'ordine è quello di layers), coi vicini che ha: per misurarle.
static func shape_of(worn: Array[GearPieceData], layer: int) -> Array:
	var whole: Array = []
	whole.resize(Mesh.ARRAY_MAX)
	_add(whole, worn[layer], worn[layer].shown(_families(worn)), Vector2i.ZERO)
	return whole


## La mano destra mentre indica, coi guanti che ha, come starebbe in piedi: punti, normali, triangoli e tessuto.
static func pointing(worn: Array[GearPieceData]) -> Array:
	var layer: int = GearPieceData.Slot.ARMS + 2
	var made: Node = worn[layer].pointing.instantiate()
	var arrays: Array = (made.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_arrays(0)
	made.free()
	arrays[Mesh.ARRAY_TEX_UV] = _on_sheet(worn[layer], _corner(layer)) * (arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array)
	return arrays


## Fin dove arriva in alto un pezzo, in piedi come l'ha fatto il forno.
static func top_of(piece: GearPieceData) -> float:
	var top: float = 0.0
	for at: Vector3 in _shape(piece)[0][Mesh.ARRAY_VERTEX] as PackedVector3Array:
		top = maxf(top, at.y)
	return top


## Dove sta sul foglio il punto più davanti della figura a quell'altezza e a quella distanza dal mezzo (x, y), in
## piedi come l'ha fatta il forno: gli occhi, per esempio. Un pezzo ha più versioni, ognuna col suo posto sul foglio.
static func front_spot(mesh: ArrayMesh, at: Vector2) -> Vector2:
	var whole: Array = mesh.surface_get_arrays(0)
	var points: PackedVector3Array = whole[Mesh.ARRAY_VERTEX]
	var spots: PackedVector2Array = whole[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = whole[Mesh.ARRAY_INDEX]
	var best: Vector2 = Vector2.ZERO
	var near: float = -INF
	for k: int in range(0, index.size(), 3):
		var a: Vector3 = points[index[k]]
		var b: Vector3 = points[index[k + 1]]
		var c: Vector3 = points[index[k + 2]]
		if not Geometry2D.point_is_inside_triangle(at, Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(c.x, c.y)):
			continue
		var share: Vector3 = Geometry3D.get_triangle_barycentric_coords(Vector3(at.x, at.y, 0.0), Vector3(a.x, a.y, 0.0), Vector3(b.x, b.y, 0.0), Vector3(c.x, c.y, 0.0))
		var depth: float = a.z * share.x + b.z * share.y + c.z * share.z
		if depth > near:
			near = depth
			best = spots[index[k]] * share.x + spots[index[k + 1]] * share.y + spots[index[k + 2]] * share.z
	return best


static func _name_of(worn: Array[GearPieceData]) -> String:
	return "|".join(worn.map(func(one: GearPieceData) -> String: return one.resource_path if one != null else ""))


static func _once(called: String, make: Callable) -> Resource:
	var there: Resource = _made[called].get_ref() as Resource if _made.has(called) else null
	if there == null:
		there = make.call()
		_made[called] = weakref(there)
	return there


static func _sew(worn: Array[GearPieceData], scarf: Texture2D) -> Texture2D:
	var whole: Image = Image.create_empty(CELL * GRID.x, CELL * GRID.y, false, Image.FORMAT_RGBA8)
	for k: int in worn.size():
		if worn[k] == null:
			continue
		var cloth: Image = (scarf if k == 1 else worn[k].cloth).get_image()
		if cloth.has_mipmaps():
			cloth.clear_mipmaps()
		cloth.convert(Image.FORMAT_RGBA8)
		whole.blit_rect(cloth, Rect2i(Vector2i.ZERO, cloth.get_size()), _corner(k))
	whole.generate_mipmaps()
	return ImageTexture.create_from_image(whole)


static func _build(worn: Array[GearPieceData]) -> ArrayMesh:
	var names: Array[StringName] = _families(worn)
	var whole: Array = []
	whole.resize(Mesh.ARRAY_MAX)
	for k: int in worn.size():
		if worn[k] != null:
			_add(whole, worn[k], worn[k].shown(names), _corner(k))
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, whole)
	return mesh


# Il set del pezzo in ogni posto.
static func _families(worn: Array[GearPieceData]) -> Array[StringName]:
	var out: Array[StringName] = []
	for slot: int in GearPieceData.Slot.size():
		out.append(worn[slot + 2].family if worn[slot + 2] != null else &"")
	return out


# Dal foglio di un pezzo al foglio intero.
static func _on_sheet(piece: GearPieceData, corner: Vector2i) -> Transform2D:
	return Transform2D(0.0, Vector2(piece.cloth.get_size()) / Vector2(GRID * CELL), 0.0, Vector2(corner) / Vector2(GRID * CELL))


static func _corner(k: int) -> Vector2i:
	var cell: int = k if k == 0 else k + 1
	return Vector2i(cell % GRID.x, cell / GRID.x) * CELL


# Le forme di un pezzo e, per ogni parte, dove cominciano e finiscono i suoi punti e i suoi triangoli: il forno
# le scrive una dopo l'altra.
static func _shape(piece: GearPieceData) -> Array:
	if not _read.has(piece):
		var model: Node = piece.model.instantiate()
		var arrays: Array = (model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_arrays(0)
		model.free()
		var scraps: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var spans: Array[Vector4i] = []
		for k: int in piece.needs.size():
			spans.append(Vector4i(-1, 0, -1, 0))
		for j: int in scraps.size():
			var k: int = roundi(scraps[j].x)
			spans[k] = Vector4i(j if spans[k].x < 0 else spans[k].x, j + 1, spans[k].z, spans[k].w)
		for j: int in index.size():
			var k: int = roundi(scraps[index[j]].x)
			spans[k] = Vector4i(spans[k].x, spans[k].y, j if spans[k].z < 0 else spans[k].z, j + 1)
		_read[piece] = [arrays, spans]
	return _read[piece]


# Aggiunge le parti che si vedono; le altre si lasciano fuori coi loro punti.
static func _add(whole: Array, piece: GearPieceData, shown: PackedByteArray, corner: Vector2i) -> void:
	var part: Array = _shape(piece)[0]
	var spans: Array[Vector4i] = _shape(piece)[1]
	var points: int = part[Mesh.ARRAY_VERTEX].size()
	var spots: PackedVector2Array = part[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = part[Mesh.ARRAY_INDEX]
	var place: Transform2D = _on_sheet(piece, corner)
	for id: int in ARRAYS + [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
		if whole[id] == null:
			whole[id] = part[id].slice(0, 0)
	for k: int in spans.size():
		if shown[k] == 0:
			continue
		var span: Vector4i = spans[k]
		var move: int = whole[Mesh.ARRAY_VERTEX].size() - span.x
		for id: int in ARRAYS:
			var wide: int = part[id].size() / points
			whole[id].append_array(part[id].slice(span.x * wide, span.y * wide))
		whole[Mesh.ARRAY_TEX_UV].append_array(place * spots.slice(span.x, span.y))
		var own: PackedInt32Array = index.slice(span.z, span.w)
		for j: int in own.size():
			own[j] += move
		whole[Mesh.ARRAY_INDEX].append_array(own)
