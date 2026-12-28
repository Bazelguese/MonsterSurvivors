extends SceneTree
# Fotografa nel motore i modelli fatti da tools/tamer_gear.py (vuole xvfb-run e --fixed-fps 60).
# Argomenti: cartella nome:gradi@movimento@alto@quota@lato/... (gli ultimi si possono lasciare fuori; set3 = un set di oggi).
var view: SubViewport
var cam: Camera3D
var m: TamerModel
func _initialize() -> void: go()
func go() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	view = SubViewport.new(); view.own_world_3d = true; view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.27, 0.28, 0.285)
	view.add_child(env)
	m = (load("res://scenes/tamer_model.tscn") as PackedScene).instantiate() as TamerModel
	view.add_child(m)
	cam = Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(cam); cam.current = true
	view.size = Vector2i(840, 1140)
	await process_frame
	m.set_feet_light(Color.TRANSPARENT, 0.0, 0.0)
	for k: int in range(1, a.size()):
		var name_: String = a[k].get_slice(":", 0)
		if name_.begins_with("set"):
			var p: Array[TamerPieceData] = []
			for slot: int in 3: p.append(m.wardrobe.sets[name_.trim_prefix("set").to_int()].piece(slot))
			m.wear_pieces(m.wardrobe.body, m.wardrobe.scarves[0], p)
		else:
			var doc := GLTFDocument.new(); var st := GLTFState.new()
			doc.append_from_file(a[0].path_join(name_ + ".glb"), st)
			var made: Node = doc.generate_scene(st)
			for n: Node in made.find_children("*", "", true, false): n.owner = made
			var pack := PackedScene.new(); pack.pack(made)
			var img := Image.load_from_file(a[0].path_join(name_ + ".png"))
			m.wear(pack, ImageTexture.create_from_image(img))
			if "raven_legs" in name_ or "stag_legs" in name_:      # niente spacco dietro, come dichiarano i set di oggi
				m._cloth = TamerCloth.new()
				m._cloth.setup(m._skeleton, m.config, m._mesh, true)
		m.shade(&"shadow_color", Color.TRANSPARENT)
		for shot: String in a[k].get_slice(":", 1).split("/"):
			var parts: PackedStringArray = shot.split("@")
			var deg: float = parts[0].to_float()
			# gradi@movimento@quanto@alto@quota
			var move: String = parts[1] if parts.size() > 1 else "idle"
			var tall: float = parts[2].to_float() if parts.size() > 2 else 2.12
			var mid: float = parts[3].to_float() if parts.size() > 3 else 0.98
			cam.size = tall
			cam.basis = Basis(Vector3.RIGHT, -deg_to_rad(8.0))
			cam.position = Vector3.RIGHT * (parts[4].to_float() if parts.size() > 4 else 0.0) + Vector3.UP * mid + cam.basis.z * 6.0
			m.position = Vector3.ZERO
			m.stand()
			m.face_now(Vector2.from_angle(PI * 0.5 - deg_to_rad(deg)))
			m.set_process(true)
			RenderingServer.render_loop_enabled = false
			if move == "run":
				for w: int in 50: 
					m.on_moved(Vector2.from_angle(PI * 0.5 - deg_to_rad(deg)) * 6.0); await process_frame
			else:
				m.on_moved(Vector2.ZERO)
				for w: int in 30: await process_frame
			RenderingServer.render_loop_enabled = true
			for w: int in 3: await process_frame
			await RenderingServer.frame_post_draw
			view.get_texture().get_image().save_png(a[0].path_join("%s_%s_%s%s.png" % [name_, move, parts[0], ("_z" + parts[2] if parts.size() > 2 else "")]))
	print("FINITO"); quit()
