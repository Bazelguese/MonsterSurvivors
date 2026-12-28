extends "res://scripts/zones_spike/wood_test.gd"
# Le bozze dell'aspetto del Bosco: --look=0 (com'è) 1, 2, 3; --spots=nome:x:z,... --tilt= --turn= --clock=
var dir: String = OS.get_environment("BOZ")
const C: Dictionary = {
	1: {litter_a="38291a", litter_b="604628", moss_a="4f6e34", moss_b="7f9a4a", leaf_x="6b4a26", leaf_y="8a6a34", trail_a="4e3d2a", trail_b="80684a", cap_color="d8b878", bloom_color="b48ad0", stone_a="444c4c", stone_b="727c78", stone_c="a4ada4", glow_color="000000", mist_color="46686a",
		wood_soil="22301c", wood_low="304a2c", wood_high="54723f", wood_leaf="2a4c30", wood_leaf_high="628a48", bark_dark="4a3828", bark_light="8a7050", p_low="2f5230", p_high="78a052", mist_most=0.55, moss_much=0.95, leaf_much=0.35, litter_more=0.0, barky=1.0, sun=Color(0.70, 0.90, 1.0), shade=Color(0.26, 0.35, 0.50)},
	2: {litter_a="1c1a1c", litter_b="35302e", moss_a="24484a", moss_b="3d7466", leaf_x="4a4038", leaf_y="6d6250", trail_a="454258", trail_b="7a7690", cap_color="7ff2dc", bloom_color="d8d2f0", stone_a="2a3040", stone_b="4c5870", stone_c="8b9ab0", glow_color="3fd6c0", mist_color="2e4f78",
		wood_soil="151d1e", wood_low="1b3634", wood_high="2f5a4c", wood_leaf="17353a", wood_leaf_high="3b7068", bark_dark="3a3444", bark_light="74708a", p_low="183a38", p_high="4c8a70", mist_most=0.75, moss_much=0.8, leaf_much=0.22, litter_more=0.05, barky=0.8, sun=Color(0.58, 0.8, 1.12), shade=Color(0.24, 0.33, 0.56)},
	3: {litter_a="3c1c10", litter_b="74401e", moss_a="4a4a1e", moss_b="74702a", leaf_x="d0521c", leaf_y="f0a83a", trail_a="48362a", trail_b="80654a", cap_color="e04a30", bloom_color="e0c890", stone_a="35302e", stone_b="60574f", stone_c="93887a", glow_color="000000", mist_color="6e5650",
		wood_soil="38220f", wood_low="5e3f1c", wood_high="8a6a2a", wood_leaf="8e3216", wood_leaf_high="e88a2a", bark_dark="2a2422", bark_light="665a50", p_low="6a3c14", p_high="d89a38", mist_most=0.6, moss_much=0.6, leaf_much=0.85, litter_more=0.22, barky=0.35, sun=Color(1.06, 0.88, 0.72), shade=Color(0.4, 0.33, 0.44)}}

func _shader(n: String) -> Shader:
	var s: Shader = Shader.new()
	s.code = FileAccess.get_file_as_string("%s/%s.gdshader" % [dir, n])
	return s

func _mesh(n: String) -> ArrayMesh:
	var v: PackedVector3Array = []; var c: PackedColorArray = []; var pv: PackedVector3Array = []; var pc: PackedColorArray = []
	for line: String in FileAccess.get_file_as_string("%s/%s.obj" % [dir, n]).split("\n"):
		var w: PackedStringArray = line.split(" ")
		if w[0] == "v": v.append(Vector3(float(w[1]), float(w[2]), float(w[3]))); c.append(Color(float(w[4]), float(w[5]), float(w[6])))
		elif w[0] == "f":
			for k: int in [1, 2, 3]: pv.append(v[int(w[k]) - 1]); pc.append(c[int(w[k]) - 1])
	var a: Array = []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = pv; a[Mesh.ARRAY_COLOR] = pc
	var m: ArrayMesh = ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

func _paint(m: ShaderMaterial, look: int) -> void:
	m.set_shader_parameter(&"look", look)
	for k: String in C[look]:
		m.set_shader_parameter(k, Color(C[look][k]) if C[look][k] is String else C[look][k])

func _many(at: Array[Transform3D], mesh: Mesh, mat: Material, dice: RandomNumberGenerator, into: Node) -> void:
	var mm: MultiMesh = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = at.size()
	for k: int in at.size(): mm.set_instance_transform(k, at[k]); mm.set_instance_color(k, Color.WHITE); mm.set_instance_custom_data(k, Color(dice.randf(), 2.0 if mesh is ArrayMesh else dice.randf(), 0, 0))
	var i: MultiMeshInstance3D = MultiMeshInstance3D.new(); i.multimesh = mm; i.material_override = mat; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.custom_aabb = AABB(Vector3(-2000, -300, -2000), Vector3(4000, 800, 4000)); into.add_child(i)

func _shoot() -> void:
	var look: int = int(_options.get("look", "0"))
	if look > 0:
		(load("res://data/config/wilds.tres") as WildsConfig).plants_per_tile = int(_options.get("many", "1250"))
	var game: Node = await _start(GAME)
	for k: int in 30: await get_tree().process_frame
	var land: WildsLand = game.find_children("*", "WildsLand", true, false)[0]
	var grow: WildsGrowth = game.find_children("*", "WildsGrowth", true, false)[0]
	var tamer: Tamer = game.get_node("Tamer")
	var camera: CameraRig = game.get_node("CameraRig")
	var spots: Dictionary = {}
	for s: String in _options["spots"].split(","):
		spots[s.get_slice(":", 0)] = Vector2(float(s.get_slice(":", 1)), float(s.get_slice(":", 2)))
	game.get_node("RunSystem")._elapsed = float(_options.get("clock", "200"))
	var extra: Array[ShaderMaterial] = []
	var view: Array[ShaderMaterial] = []
	if look > 0:
		var img: Image = Image.load_from_file(dir + "/plants.png"); img.generate_mipmaps()
		var g: Shader = _shader("ground"); var t: Shader = _shader("tree")
		for m: ShaderMaterial in land.grounds(): m.shader = g; _paint(m, look)
		for m: ShaderMaterial in [grow._near_material, grow._far_material]: m.shader = t; _paint(m, look)
		grow.plant_material.shader = _shader("plant"); _paint(grow.plant_material, look)
		grow.plant_material.set_shader_parameter(&"wood_low", Color(C[look].p_low)); grow.plant_material.set_shader_parameter(&"wood_high", Color(C[look].p_high))
		grow.plant_material.set_shader_parameter(&"sheet", ImageTexture.create_from_image(img))
		var prop: ShaderMaterial = grow._near_material.duplicate(); prop.shader = _shader("prop"); _paint(prop, look)
		prop.set_shader_parameter(&"swap_at", 0.0); prop.set_shader_parameter(&"opening", Vector2.ZERO); extra.append(prop)
		grow._materials()  # (stessi materiali: la luce dell'ora la ricevono da WildsGrowth)
		var dice: RandomNumberGenerator = RandomNumberGenerator.new(); dice.seed = 5
		var ground: Image = WildsLand.GROUND.get_image()
		if ground.is_compressed(): ground.decompress()
		var rect: Rect2 = land.terrain.shape.field if land.terrain.shape != null else Rect2()
		var road := func(p: Vector2) -> float: return ground.get_pixelv(Vector2i(((p - rect.position) / rect.size * Vector2(ground.get_size() - Vector2i.ONE)).clamp(Vector2.ZERO, Vector2(ground.get_size() - Vector2i.ONE)))).r * 16.0
		for kind: Array in [["log", 16, 0.9, 1.5, 7.0], ["stump", 12, 0.8, 1.3, 6.5], ["stones", 34, 0.7, 1.7, 5.5], ["shrooms", 40, 0.6, 1.3, 5.0], ["bramble", 26, 0.8, 1.5, 6.0]]:
			var list: Array[Transform3D] = []
			for s: String in spots:
				for n: int in kind[1]:
					for tries: int in 20:
						var p: Vector2 = spots[s] + Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf()) * 62.0
						if p.distance_to(spots[s]) < 5.0 or road.call(p) < kind[4] or not SHAPE.is_free(p, false): continue
						var b: Basis = Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(kind[2], kind[3]))
						list.append(Transform3D(b, TerrainData.ground(land.terrain, p, -0.05))); break
			_many(list, _mesh(kind[0]), prop, dice, game)
		for m: MultiMeshInstance3D in grow._near:
			if m.multimesh.mesh.resource_path.contains("bush"): m.multimesh.mesh = _mesh("bramble")
		var quad: QuadMesh = QuadMesh.new()
		var add := func(shader: String, tone: String, count: int, low: float, high: float, wide: float, big: float) -> void:
			var m: ShaderMaterial = ShaderMaterial.new(); m.shader = _shader(shader); m.set_shader_parameter(&"tone", Color(tone)); m.set_shader_parameter(&"big", big); m.set_shader_parameter(&"way", NUMBERS.sun_way.normalized()); view.append(m)
			var list: Array[Transform3D] = []
			for s: String in spots:
				for n: int in count:
					var p: Vector2 = spots[s] + Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf()) * wide
					list.append(Transform3D(Basis.IDENTITY, TerrainData.ground(land.terrain, p, dice.randf_range(low, high))))
			_many(list, quad, m, dice, game)
		if look == 1: add.call("beam", "24383a", 18, 0.0, 0.1, 55.0, 1.0)
		if look == 2:
			add.call("beam", "2a4a78", 26, 0.0, 0.1, 55.0, 1.0)
			add.call("spark", "c8f07a", 150, 0.5, 3.0, 45.0, 0.42)
		if look == 3: add.call("beam", "4a3420", 18, 0.0, 0.1, 55.0, 1.0)
	for c: Node in get_tree().get_nodes_in_group(HudCurtain.IN_BURST):
		if c is CanvasLayer: c.visible = false
	var night: Resource = load("res://data/wood/hour_night.tres")
	for s: String in spots:
		tamer.on_start_drawn(spots[s])
		if _options.has("turn"): camera.on_looked(Vector2(float(_options["turn"]) / camera.free_config.turn_per_pixel, 0))
		if _options.has("horde"): (game.find_children("*", "Horde", true, false)[0] as Horde).spawn(int(_options["horde"]))
		for n: int in 60 * int(_options.get("wait", "4")):
			tamer.on_heal_requested(999.0)
			await get_tree().process_frame
		for tilt: String in _options.get("tilt", "45").split(","):
			camera.on_looked(Vector2(0, -9999)); camera.on_looked(Vector2(0, (float(tilt) - camera.free_config.tilt_min) / camera.free_config.tilt_per_pixel))
			for n: int in 45: await get_tree().process_frame
			if look > 0:
				for m: ShaderMaterial in extra: WildsLand.shine(m, night)
				for m: ShaderMaterial in land.all_materials() + grow._materials() + extra: m.set_shader_parameter(&"sun_color", C[look].sun); m.set_shader_parameter(&"shade_color", C[look].shade)
			for m: ShaderMaterial in extra:
				m.set_shader_parameter(&"walker_at", tamer.global_position + Vector3.UP * 0.9); m.set_shader_parameter(&"in_woods", 1.0)
			var b: Basis = get_viewport().get_camera_3d().global_basis
			for m: ShaderMaterial in view: m.set_shader_parameter(&"cam_right", b.x); m.set_shader_parameter(&"cam_up", b.y); m.set_shader_parameter(&"clock", 5.0)
			RenderingServer.render_loop_enabled = true
			for n: int in 4: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_options["shots"], s, tilt])
			RenderingServer.render_loop_enabled = false
