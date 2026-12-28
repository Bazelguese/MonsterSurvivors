extends SceneTree
## Prende i modelli sfornati in docs/bozze/hub/sorgenti (cabina, cortile, via, bagni; i comandi per
## rifarli sono in docs/bozze/hub/LEGGIMI.md) e ne fa i file del gioco in art/hub: modello compresso,
## tessuto e luce tagliati dove finiscono. La luce è scritta a radice quadrata (hub_yard.gdshader).
## tools/godot.sh --headless --path . --script $PWD/tools/hub_pack.gd -- <cartella dei modelli>
## poi: tools/godot.sh --headless --path . --import

const OUT := "res://art/hub/"
const PLACES: PackedStringArray = ["0", "1", "2", "3", "fondo", "aria", "vn", "vw", "vs", "ve", "vf", "va", "bn", "bw", "bs", "be", "bf", "ba"]


func _initialize() -> void:
	pack.call_deferred()


func pack() -> void:
	var from: String = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	var names: PackedStringArray = PLACES
	if FileAccess.file_exists(from + "cabina.glb"):
		names = ["cabina"]
	for n: String in names:
		one(from, n)
	quit()


func one(from: String, n: String) -> void:
	var doc := GLTFDocument.new(); var state := GLTFState.new()
	assert(doc.append_from_file(from + n + ".glb", state) == OK)
	var model := doc.generate_scene(state)
	var view := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var old: Array = view.mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = old[Mesh.ARRAY_TEX_UV]
	var low := 0.0
	for p in uv: low = maxf(low, p.y)
	var cloth := Image.load_from_file(from + n + ".png")
	var tall := cloth.get_height()
	# A blocchi di 4, come vuole la luce compressa.
	var kept := mini(ceili((low * tall + 8.0) / 4.0) * 4, tall)
	for k in uv.size(): uv[k].y *= float(tall) / kept
	var arrays := []; arrays.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]: arrays[k] = old[k]
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	var where := "cabina" if n == "cabina" else "dentro_" + n
	ResourceSaver.save(mesh, OUT + where + ".res", ResourceSaver.FLAG_COMPRESS)
	cloth.crop(cloth.get_width(), kept); cloth.save_webp(ProjectSettings.globalize_path(OUT + where + ".webp"), false)
	if n != "cabina":
		var light := Image.load_from_file(from + n + "_luce.png"); light.convert(Image.FORMAT_RGB8); light.crop(light.get_width(), kept)
		var data := light.get_data()
		var table := PackedByteArray(); table.resize(256)
		for k in 256: table[k] = roundi(sqrt(k / 255.0) * 255.0)
		for k in data.size(): data[k] = table[data[k]]
		light = Image.create_from_data(light.get_width(), kept, false, Image.FORMAT_RGB8, data)
		light.save_webp(ProjectSettings.globalize_path(OUT + where + "_luce.webp"), false)
	print(where, ": ", arrays[Mesh.ARRAY_INDEX].size() / 3, " triangoli, ", cloth.get_size())
	model.free()
