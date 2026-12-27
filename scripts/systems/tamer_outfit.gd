class_name TamerOutfit
extends RefCounted
## Mette insieme i pezzi che indossa il domatore: corpo, testa, mani e vestito diventano una figura sola,
## con un foglio di tessuto solo. Così il resto (ombra, sagoma, stoffa, prove) lavora come se fosse un
## modello intero. I pezzi hanno le stesse ossa nello stesso ordine: li scrive tools/tamer_wardrobe.py.

const ARRAYS: Array[int] = [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]


## Il foglio di un vestito intero: un quarto per pezzo, il primo è il corpo.
static func sew(cloths: Array[Texture2D]) -> Texture2D:
	var side: int = cloths[0].get_width()
	var sheet: Image = Image.create_empty(side * 2, side * 2, false, Image.FORMAT_RGBA8)
	for k: int in cloths.size():
		var cloth: Image = cloths[k].get_image()
		cloth.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(cloth, Rect2i(0, 0, side, side), _corner(k) * side)
	sheet.generate_mipmaps()
	return ImageTexture.create_from_image(sheet)


## Il corpo, con addosso i pezzi: body ha già le ossa, e la sua figura diventa quella intera.
static func dress(body: MeshInstance3D, pieces: Array[TamerPieceData]) -> void:
	var whole: Array = body.mesh.surface_get_arrays(0)
	_place(whole, 0)
	for k: int in pieces.size():
		var model: Node = pieces[k].model.instantiate()
		var mesh: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var part: Array = mesh.mesh.surface_get_arrays(0)
		_place(part, k + 1)
		var first: int = (whole[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for id: int in ARRAYS + [Mesh.ARRAY_TEX_UV]:
			whole[id] = _joined(whole[id], part[id])
		var index: PackedInt32Array = part[Mesh.ARRAY_INDEX]
		for j: int in index.size():
			index[j] += first
		whole[Mesh.ARRAY_INDEX] = _joined(whole[Mesh.ARRAY_INDEX], index)
		model.free()
	var blank: Array = []
	blank.resize(Mesh.ARRAY_MAX)
	for id: int in ARRAYS + [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
		blank[id] = whole[id]
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, blank)
	body.mesh = mesh


# Il quarto di foglio di un pezzo.
static func _corner(k: int) -> Vector2i:
	return Vector2i(k % 2, k / 2)


static func _place(arrays: Array, k: int) -> void:
	var spots: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for j: int in spots.size():
		spots[j] = (spots[j] + Vector2(_corner(k))) * 0.5
	arrays[Mesh.ARRAY_TEX_UV] = spots


# Un elenco dopo l'altro, qualunque cosa contenga.
static func _joined(a: Variant, b: Variant) -> Variant:
	var out: Variant = a.duplicate()
	out.append_array(b)
	return out
