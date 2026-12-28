extends SceneTree
# look.gd -- <posto> <file luci e riprese> [wide]
func _initialize(): go.call_deferred()
func v3(t): var a = t.split_floats(","); return Vector3(a[0],a[1],a[2])
func soft(world, at, size, tone, shape, tilt=0.0):
	var m = MeshInstance3D.new(); var q = QuadMesh.new(); q.size = size; m.mesh = q; var s = ShaderMaterial.new(); s.shader = load("res://shaders/hub_soft.gdshader"); s.set_shader_parameter("tone", tone); s.set_shader_parameter("shape", shape); m.material_override = s; m.position = at; m.rotation.z = tilt; world.add_child(m)
func go():
	var A = OS.get_cmdline_user_args(); var D = A[1].get_base_dir(); root.size = Vector2i(1920,1080) if A.size()>2 else Vector2i(1280,720)
	RenderingServer.render_loop_enabled = OS.get_environment('SHOTS') == ''
	var keys = []; var steps = []; var motes = []; var water = null
	var W = Node3D.new(); root.add_child(W)
	var doc = GLTFDocument.new(); var st = GLTFState.new(); doc.append_from_file(D+"/%s.glb" % A[0], st); var n = doc.generate_scene(st); W.add_child(n)
	for m in n.find_children("*","MeshInstance3D",true,false):
		var mesh = m.mesh if m.mesh is ArrayMesh else m.mesh.get_mesh()
		for i in mesh.get_surface_count():
			var name = mesh.surface_get_material(i).resource_name; var mat = ShaderMaterial.new(); mat.shader = load("res://shaders/habitat.gdshader")
			if name in ["crystal","glow","straw","leaf","petal","cap","sprout","shell","cloth"]: mat.set_shader_parameter("speckle", 0.12)
			m.set_surface_override_material(i, mat)
	var spots = JSON.parse_string(FileAccess.get_file_as_string(D+"/%s.json" % A[0]))
	var env = WorldEnvironment.new(); var e = Environment.new(); env.environment = e; e.background_mode = Environment.BG_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; W.add_child(env)
	var filter = load("res://scenes/hd2d_filter.tscn").instantiate(); filter.config = load("res://data/config/hub_hd2d.tres"); root.add_child(filter)
	var cam = Camera3D.new(); W.add_child(cam); cam.current = true; cam.far = 120
	var mirror = null
	var cfg = load("res://data/config/offer_stage.tres").duplicate(); var L = {"earth":"talpa_geode","water":"medusa_ciclope","fire":"furetto_mascherato","metal":"tartaruga_cyborg","nature":"lumaca_felce","air":"colibri_vortice","lightning":"lemure","corruption":"tasso_occhi"}
	var g = load("res://scripts/ui/meadow_guest.gd").new(); W.add_child(g)
	for row in FileAccess.get_file_as_string(A[1]).strip_edges().split("\n"):
		var r = row.split("|")
		match r[0]:
			"air": e.background_color = Color(r[1]); e.ambient_light_color = Color(r[2]); e.ambient_light_energy = float(r[3]); e.fog_enabled = true; e.fog_light_color = Color(r[4]); e.fog_density = float(r[5])
			"omni":
				var l = OmniLight3D.new(); l.position = v3(r[1]); l.light_color = Color(r[2]); l.light_energy = float(r[3]); l.omni_range = float(r[4]); l.shadow_enabled = r.size()>5; l.shadow_blur = 0.6; l.shadow_bias = 0.12; l.shadow_normal_bias = 3.0; W.add_child(l)
			"spot":
				var l = SpotLight3D.new(); W.add_child(l); l.position = v3(r[1]); l.look_at(v3(r[2]), Vector3(0,0,1)); l.light_color = Color(r[3]); l.light_energy = float(r[4]); l.spot_range = float(r[5]); l.spot_angle = float(r[6]); l.shadow_enabled = true; l.shadow_blur = 0.6; l.shadow_bias = 0.12; l.shadow_normal_bias = 3.0
			"soft": soft(W, v3(r[1]), Vector2(float(r[2]),float(r[3])), Color(r[4]), int(r[5]), deg_to_rad(float(r[6])))
			"moon":
				var mo = MeshInstance3D.new(); var sp = SphereMesh.new(); sp.radius = float(r[2]); sp.height = sp.radius*2; sp.radial_segments = 24; sp.rings = 12; mo.mesh = sp; var sm = StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.albedo_color = Color(r[3]); sm.disable_fog = true; mo.material_override = sm; mo.position = v3(r[1]); W.add_child(mo)
			"fall":
				var at = Vector3(float(r[1].split(",")[0]),0,float(r[1].split(",")[1])); var t = SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
				for f in [[9.4,3.3,1.25,1.4,-1.9,-1.3],[3.45,-0.1,1.5,1.9,-0.9,0.35]]:
					for i in 10:
						for j in 7:
							var P = func(a,b): var x = a/5.0-1.0; var k = b/7.0; return [Vector3(at.x+x*lerpf(f[2],f[3],k), lerpf(f[0],f[1],k), at.z+lerpf(f[4],f[5],1.0-pow(1.0-k,2.5))+(1.0-x*x)*0.4), Vector2(a/10.0,k)]
							for v in [[i,j],[i+1,j],[i+1,j+1],[i,j],[i+1,j+1],[i,j+1]]: var o = P.call(v[0],v[1]); t.set_uv(o[1]); t.add_vertex(o[0])
				var m = MeshInstance3D.new(); m.mesh = t.commit(); var s = ShaderMaterial.new(); s.shader = load("res://shaders/hub_fall.gdshader"); s.set_shader_parameter("shine", 0.55); m.material_override = s; W.add_child(m)
			"water":
				var m = MeshInstance3D.new(); var q = PlaneMesh.new(); q.size = Vector2(60,60); m.mesh = q; m.layers = 2; m.position = v3(r[1])
				mirror = load("res://scripts/systems/hub_mirror.gd").new(); root.add_child(mirror); mirror.setup(root.find_world_3d(), 120)
				var s = ShaderMaterial.new(); s.shader = load("res://shaders/habitat_water.gdshader"); s.set_shader_parameter("mirror", mirror.get_texture()); m.material_override = s; water = s; W.add_child(m)
			"guest": cfg.tall = float(r[1]); g.born(load("res://data/monsters/%s.tres" % L[A[0]]), Vector2.ZERO, cfg, load("res://data/config/eyes.tres"), load("res://data/config/duel_stage.tres")); g.stand_at(Vector2.ZERO,true); g.light_up(1.0)
			"cam": keys.append([float(r[1]), v3(r[2]), v3(r[3]), float(r[4]), float(r[5])])
			"do": steps.append(r)
			"motes": motes.append([v3(r[1]), v3(r[2]), int(r[3]), Color(r[4]), float(r[5])])
	while g.body == null: await create_timer(0.02).timeout
	var mats = []
	for m in n.find_children("*","MeshInstance3D",true,false):
		for i in m.get_surface_override_material_count(): mats.append(m.get_surface_override_material(i))
		var mesh = m.mesh
		for i in mesh.get_surface_count():
			if mesh.surface_get_material(i).resource_name == "leaf": m.get_surface_override_material(i).set_shader_parameter("sway", 0.05)
	var clouds = []
	for d in motes:
		var mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var q = QuadMesh.new(); q.size = Vector2.ONE*d[4]; mm.mesh = q; mm.instance_count = d[2]
		var mi = MultiMeshInstance3D.new(); mi.multimesh = mm; var s = StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = d[3]; s.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; mi.material_override = s; W.add_child(mi); clouds.append([mm,d])
	var clods = []
	for i in 14:
		var m = MeshInstance3D.new(); var b = BoxMesh.new(); b.size = Vector3.ONE*(0.05+0.02*(i%3)); m.mesh = b; var s = StandardMaterial3D.new(); s.albedo_color = Color("5a4638"); m.material_override = s; m.visible = false; W.add_child(m); clods.append([m,Vector3.ZERO,0.0])
	var gr = spots.ground
	var high = func(x,z):
		var a = clampf((x-gr.at[0])/gr.step,0,gr.wide-1.001); var h = gr.rows.size()/int(gr.wide); var c = clampf((z-gr.at[1])/gr.step,0,h-1.001); var i = int(a); var j = int(c); var w = int(gr.wide)
		return lerpf(lerpf(gr.rows[j*w+i],gr.rows[j*w+i+1],a-i), lerpf(gr.rows[(j+1)*w+i],gr.rows[(j+1)*w+i+1],a-i), c-j)
	var at = Vector3.ZERO; var step = 0; var gone = 0.0; var from = Vector3.ZERO; var t = 0.0; var dt = 1.0/30.0; var last = Vector3.ZERO; var smooth = Vector3.ZERO; var wet = 0.0; var nextdig = 0.0
	var spot = func(txt): var a = v3(txt); return Vector3(a.x, a.y if absf(a.y) > 0.001 else high.call(a.x,a.z), a.z)
	at = spot.call(steps[0][2]); from = at
	var enter = func(r):
		if r.size() > 4 and r[4] != "": if g.is_mirrored() == ((r[4]=="1") == g.data.sprite_faces_right): g.turn_round(r[4]=="1")
		if r[1] in ["stay","dig"]: g.body.pace = 1.0; g.body.play(g.move_name(r[5]), 0.2)
	await process_frame
	enter.call(steps[0])
	var total = float(OS.get_environment("SECS")) if OS.has_environment("SECS") else keys[-1][0]
	var skip = OS.get_environment("SHOTS")
	while t < total:
		var r = steps[mini(step, steps.size()-1)]; gone += dt; var long = float(r[3]); var u = clampf(gone/long,0,1)
		match r[1]:
			"walk":
				var to = spot.call(r[2]); var ez = u*u*(3-2*u)*0.35+u*0.65; var p = from.lerp(to,ez); p.y = high.call(p.x,p.z); var pace = Vector2(p.x-at.x,p.z-at.z).length()/dt; at = p
				var clip = g.move_name("go")
				if g.body.clip != clip: g.body.play(clip, 0.2)
				g.body.pace = clampf(pace/g.body.ground_speed(clip,g.side), 0.4, 1.6)
			"hop":
				var to = spot.call(r[2])
				if g.body.clip != g.move_name("hop") or gone <= dt*1.5: g.body.play(g.move_name("hop"), 0.1); g.body.pace = g.body.clip_seconds(g.move_name("hop"))/long
				var a = smoothstep(0.22,0.8,u); at = from.lerp(to,a); at.y += 4*a*(1-a)*float(r[5])
			"fly":
				var to = v3(r[2]); var e2 = u*u*(3-2*u); at = from.lerp(to, e2); at.y += float(r[5])*4*u*(1-u) + 0.05*sin(t*3)
				var fclip = g.move_name("go")
				if g.body.clip != fclip: g.body.play(fclip, 0.2)
				g.body.pace = 1.0
			"swim": var to = v3(r[2]); at = from.lerp(to, u*u*(3-2*u)); at.y += 0.07*sin(t*2.4)
			"dig":
				if t > nextdig:
					nextdig = t + 0.42
					for i in 5: var c = clods[randi()%14]; c[0].position = at+Vector3(0.45*(1 if r[4]=="1" else -1),0.2,0.12); c[1] = Vector3(randf_range(-2.6,-0.6)*(1 if r[4]=="1" else -1),randf_range(1.6,3.2),randf_range(-0.2,1.2)); c[2] = 1.2; c[0].visible = true
		wet = move_toward(wet, 1.0 if r[1]=="swim" else 0.0, dt*1.5)
		if u >= 1.0 and step < steps.size()-1: step += 1; gone = 0.0; from = at if r[1]!="swim" else v3(r[2]); enter.call(steps[step])
		for c in clods:
			if c[2] <= 0: continue
			c[2] -= dt; c[1].y -= 9*dt; c[0].position += c[1]*dt; c[0].rotation += Vector3(4,3,5)*dt
			var low = high.call(c[0].position.x,c[0].position.z)+0.03
			if c[0].position.y < low: c[1] = Vector3.ZERO; c[0].position.y = low
			if c[2] <= 0: c[0].visible = false
		g.feet = at - Vector3(0,g._sunk,0); g.home = g.feet
		smooth = at if t == 0 else smooth.lerp(at, 1-exp(-dt*2.2))
		var k = 0
		while k < keys.size()-2 and t > keys[k+1][0]: k += 1
		var A0 = keys[maxi(k-1,0)]; var A1 = keys[k]; var A2 = keys[k+1]; var A3 = keys[mini(k+2,keys.size()-1)]; var q = clampf((t-A1[0])/(A2[0]-A1[0]),0,1); q = q if k>0 and k<keys.size()-2 else q
		var eye = A1[1].cubic_interpolate_in_time(A2[1],A0[1],A3[1],q,A2[0]-A1[0],minf(A0[0]-A1[0],-0.01),maxf(A3[0]-A1[0],A2[0]-A1[0]+0.01)); var see = A1[2].lerp(A2[2], q*q*(3-2*q)); var fol = lerpf(A1[4],A2[4],q*q*(3-2*q))
		cam.position = eye + Vector3(0.03*sin(t*0.7),0.03*sin(t*0.9),0); cam.look_at(see.lerp(smooth+Vector3(0,0.55,0),fol)); cam.fov = lerpf(A1[3],A2[3],q*q*(3-2*q))
		var b = cam.basis.get_euler(); g.face(rad_to_deg(-b.x)*0.3, rad_to_deg(b.y)); g.pose()
		for m in mats: m.set_shader_parameter("clock", t)
		if mirror: mirror.follow(cam, Vector2(root.size), 0.6); water.set_shader_parameter("clock", t); water.set_shader_parameter("swimmer", Vector3(at.x,at.z,wet))
		for c in clouds:
			var d = c[1]
			for i in d[2]:
				var f = func(z): return fposmod(sin(i*12.9898+z*78.2)*43758.5,1.0)
				c[0].set_instance_transform(i, Transform3D(Basis(), d[0]+Vector3(d[1].x*(f.call(1)-0.5)+0.25*sin(t*0.5+i), d[1].y*(fposmod(f.call(2)+t*0.02*(1+f.call(4)),1.0)-0.5), d[1].z*(f.call(3)-0.5)+0.2*cos(t*0.4+i))))
		t += dt
		if skip != "":
			var f = roundi(t*30)
			if f % int(skip) == 0:
				RenderingServer.render_loop_enabled = true
				for i in 2: await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/film_%s_%03d.png" % [D, A[0], f/int(skip)]); RenderingServer.render_loop_enabled = false; continue
		await process_frame
	quit()
