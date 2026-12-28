extends SceneTree
# Bozza: fotografa i posti dell'hub da dove si vuole. Usa e getta.
# righe: nome|dentro/fuori/notte|occhio x,y,z|guarda x,y,z|lente|domatore x,z,gradi o -|set o -|posa
const S = "/tmp/claude-0/s/199750628405/scratchpad/dk/"
func _initialize(): go.call_deferred()
func v3(t): var a = t.split_floats(","); return Vector3(a[0],a[1],a[2])
func go():
	var args = OS.get_cmdline_user_args()
	var rows = FileAccess.get_file_as_string(args[0]).strip_edges().split("\n")
	var wide = args.size() > 1
	root.size = Vector2i(1920,1080) if wide else Vector2i(960,540)
	RenderingServer.render_loop_enabled = false
	var hub = load("res://scenes/hub.tscn").instantiate()
	if rows[0].begins_with("#"):
		var all: Array[HubCreature] = []
		for t in rows[0].substr(1).split(";"):
			var a = t.split(","); var c = HubCreature.new(); c.monster = load("res://data/monsters/%s.tres" % a[0]); c.at = Vector2(float(a[1]),float(a[2])); c.tall = float(a[3]); c.mirrored = a[4]=="1"; c.high = float(a[5]); all.append(c)
		hub.config = hub.config.duplicate(); hub.config.creatures = all
		rows.remove_at(0)
	root.add_child(hub)
	for i in 20: await process_frame
	hub._hint_left = 0.0
	var w = load("res://data/tamer/wardrobe.tres")
	for row in rows:
		var r = row.split("|")
		var inside = r[1] == "dentro"
		if inside != hub.is_inside():
			hub.process_mode = Node.PROCESS_MODE_INHERIT
			hub._pass_door()
			while hub.is_crossing() or hub._dark > 0.0 or hub.is_inside() != inside: await process_frame
		if not inside: hub._night = r[1] == "notte"; hub._show_hour()
		else: hub._yard.open_front(false)
		hub.process_mode = Node.PROCESS_MODE_INHERIT
		var t = hub._tamer
		if r[6] != "-":
			var look = TamerLook.new()
			if r[6] != "classe": look.put_all(load("res://data/tamer/sets/%s.tres" % r[6]))
			t.wear_look(look, load("res://data/classes/stratega.tres") if ResourceLoader.exists("res://data/classes/stratega.tres") else null)
			hub._tone(hub.config.yard_tones if inside else (hub.config.night if hub._night else hub.config.day).tamer)
		if r.size() > 8 and r[8] == "via":
			for k in [["tone_dark",Color(0.40,0.29,0.26)],["tone_middle",Color(1.05,0.82,0.62)],["tone_light",Color(1.7,1.32,0.92)],["rim_color",Color(1.0,0.62,0.28)],["rim_strength",1.7],["light_from",Vector3(0.6,0.55,0.35)]]: t.paint(k[0],k[1])
		hub._paper.visible = false
		t.visible = r[5] != "-"
		if t.visible:
			var p = r[5].split_floats(",")
			hub.put(Vector2(p[0],p[1]), 0.0)
			t.act(r[7] if r.size()>7 else "idle", 0.0)
			t.face_now(Vector2.from_angle(deg_to_rad(p[2])))
			for i in 40: await process_frame
		if inside: hub._yard.open_front(false)
		hub.set_process(false); hub.set_process_input(false)
		var c = hub._camera
		c.position = v3(r[2]); c.look_at(v3(r[3])); c.fov = float(r[4])
		if inside: hub._yard.live(0.016, t.position)
		else: hub._basin.live(0.016, c.global_position)
		if r.size() > 9:
			var g = r[9].split_floats(",")
			for i in g.size(): hub._basin._hides[i].set_shader_parameter(&"tint", Color(g[i],g[i],g[i]*1.05))
		hub._look_up_from_water(); hub._black.color.a = 0.0
		t.fade_near(0.0)
		RenderingServer.render_loop_enabled = true
		for i in 4: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(S+"r/"+r[0]+".png")
		RenderingServer.render_loop_enabled = false
		hub.set_process(true)
		print("fatto ", r[0])
	quit()
