extends SceneTree
# righe: nome|mostro|x,y,z (y - = terreno)|alto|clip|quota 0-1|destra 0/1|occhio|guarda|lente|luce x,y,z;colore;forza;raggio|fuoco?
func _initialize(): go.call_deferred()
var kit
func v3(t): var a = t.split_floats(","); return Vector3(a[0],a[1],a[2])
func go():
	var args = OS.get_cmdline_user_args(); var rows = FileAccess.get_file_as_string(args[0]).strip_edges().split("\n"); var wide = args.size()>1
	root.size = Vector2i(1920,1080) if wide else Vector2i(960,540)
	RenderingServer.render_loop_enabled = false
	var st = load("res://scripts/ui/offer_stage.gd").new(); root.add_child(st); st._tamer.visible = false
	st.set_process(false); st._light = 1.0; st._tell_picture(); st._lantern.visible = false
	st._world.process_mode = Node.PROCESS_MODE_INHERIT
	st._world.size = root.size
	for v in [st._world, st._mirror]: v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	kit = load(args[0].get_base_dir()+"/kit.gd").new(); kit.put(st._world)
	var L = {"fuoco":"furetto_mascherato","acqua":"medusa_ciclope","terra":"talpa_geode","aria":"colibri_vortice","metallo":"tartaruga_cyborg","natura":"lumaca_felce","fulmine":"lemure","buio":"tasso_occhi"}
	for row in rows:
		if row.begins_with("#"): continue
		var r = row.split("|"); var g = null
		var cfg = st.CONFIG.duplicate(); cfg.tall = float(r[3])
		var a = r[2].split(",")
		g = load("res://scripts/ui/meadow_guest.gd").new(); st._world.add_child(g)
		g.born(load("res://data/monsters/%s.tres" % L[r[1]]), Vector2(float(a[0]),float(a[2])), cfg, st.EYE_MAP, st._moves)
		g.stand_at(Vector2(float(a[0]),float(a[2])), r[6]=="1")
		if a[1] != "-": g.feet.y = float(a[1]); g.home.y = g.feet.y
		g.light_up(1.0)
		var c = st._camera; c.position = v3(r[7]); c.look_at(v3(r[8])); c.fov = float(r[9])
		var e = c.basis.get_euler(); g.face(rad_to_deg(-e.x)*0.3, rad_to_deg(e.y))
		var lamp = null
		if r.size()>10 and r[10] != "":
			var q = r[10].split(";"); lamp = OmniLight3D.new(); lamp.position = v3(q[0]); lamp.light_color = Color(q[1]); lamp.light_energy = float(q[2]); lamp.omni_range = float(q[3]); lamp.shadow_enabled = true; st._world.add_child(lamp)
		while g.body == null: await create_timer(0.02).timeout
		for i in 20: await process_frame
		if r[4] != "":
			var n = g.move_name(r[4]); g.body.play(n, 0.0, g.body.clip_seconds(n)*float(r[5])); g.body.pace = 0.001
			for i in 3: await process_frame
		if a[1] != "-": g.feet.y = float(a[1]); g.pose()
		st._mirror.follow(c, Vector2(root.size), 0.6)
		RenderingServer.render_loop_enabled = true
		for i in 3: await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0].get_base_dir(), r[0]])
		RenderingServer.render_loop_enabled = false
		g.queue_free(); if lamp: lamp.queue_free()
		await process_frame
	quit()
