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


## Il corpo e quello che ha addosso, nell'ordine delle caselle: corpo, sciarpa, poi i posti (null = niente).
static func layers(wardrobe: GearWardrobeData, pieces: Array[GearPieceData]) -> Array[GearPieceData]:
	var out: Array[GearPieceData] = [wardrobe.body, wardrobe.scarf]
	for slot: int in GearPieceData.Slot.size():
		var here: Array[GearPieceData] = pieces.filter(func(one: GearPieceData) -> bool: return one != null and one.slot == slot)
		out.append(here[0] if not here.is_empty() else null)
	return out


## Il foglio di tessuto di tutta la figura.
static func sew(worn: Array[GearPieceData], scarf: Texture2D) -> Texture2D:
	var sheet: Image = Image.create_empty(CELL * GRID.x, CELL * GRID.y, false, Image.FORMAT_RGBA8)
	for k: int in worn.size():
		if worn[k] == null:
			continue
		var cloth: Image = (scarf if k == 1 else worn[k].cloth).get_image()
		if cloth.has_mipmaps():
			cloth.clear_mipmaps()
		cloth.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(cloth, Rect2i(Vector2i.ZERO, cloth.get_size()), _corner(k))
	sheet.generate_mipmaps()
	return ImageTexture.create_from_image(sheet)


## La figura del corpo, che ha già le ossa, diventa quella intera.
static func dress(body: MeshInstance3D, worn: Array[GearPieceData]) -> void:
	var names: Array[StringName] = []
	for slot: int in GearPieceData.Slot.size():
		names.append(worn[slot + 2].family if worn[slot + 2] != null else &"")
	var whole: Array = []
	whole.resize(Mesh.ARRAY_MAX)
	for k: int in worn.size():
		if worn[k] != null:
			_add(whole, worn[k], worn[k].shown(names), _corner(k))
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, whole)
	body.mesh = mesh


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
	var place: Transform2D = Transform2D(0.0, Vector2(piece.cloth.get_size()) / Vector2(GRID * CELL), 0.0, Vector2(corner) / Vector2(GRID * CELL))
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
