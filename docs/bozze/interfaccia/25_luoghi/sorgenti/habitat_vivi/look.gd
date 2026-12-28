extends SceneTree
# look.gd -- <posto> <file luci e riprese> [wide]
func _initialize(): go.call_deferred()
func v3(t): var a = t.split_floats(","); return Vector3(a[0],a[1],a[2])
func soft(world, at, size, tone, shape, tilt=0.0):
	var m = MeshInstance3D.new(); var q = QuadMesh.new(); q.size = size; m.mesh = q; var s = ShaderMaterial.new(); s.shader = load("res://shaders/hub_soft.gdshader"); s.set_shader_parameter("tone", tone); s.set_shader_parameter("shape", shape); m.material_override = s; m.position = at; m.rotation.z = tilt; world.add_child(m)
func go():
	var A = OS.get_cmdline_user_args(); var D = A[1].get_base_dir(); root.size = Vector2i(1920,1080) if A.size()>2 else Vector2i(1280,720)
	RenderingServer.render_loop_enabled = false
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
				var s = ShaderMaterial.new(); s.shader = load("res://shaders/habitat_water.gdshader"); s.set_shader_parameter("mirror", mirror.get_texture()); m.material_override = s; W.add_child(m)
			"guest": cfg.tall = float(r[1]); g.born(load("res://data/monsters/%s.tres" % L[A[0]]), Vector2.ZERO, cfg, load("res://data/config/eyes.tres"), load("res://data/config/duel_stage.tres")); g.stand_at(Vector2.ZERO,true); g.light_up(1.0)
			"shot":
				# nome, tratto, punto 0-1, clip, quota, destra, occhio, sguardo, lente
				var p
				if r[2].contains(","):
					p = r[2].split_floats(","); var gr = spots.ground
					if absf(p[1]) < 0.001: p[1] = gr.rows[roundi((p[2]-gr.at[1])/gr.step)*int(gr.wide)+roundi((p[0]-gr.at[0])/gr.step)]
				else:
					var list = spots[r[2]]; p = list if not list[0] is Array else list[int(float(r[3])*(list.size()-1))]
				while g.body == null: await create_timer(0.02).timeout
				if (g.is_mirrored() == (r[6]=="1")) == (g.data.sprite_faces_right): pass
				g._turn_right = r[6]=="1"; g._arrive()
				for i in 25: await process_frame
				var c = g.move_name(r[4]); g.body.play(c, 0.0, g.body.clip_seconds(c)*float(r[5])); g.body.pace = 0.001
				for i in 3: await process_frame
				g.feet = Vector3(p[0],p[1]-g._sunk,p[2]); g.home = g.feet
				cam.position = v3(r[7]); cam.look_at(v3(r[8])); cam.fov = float(r[9]); var b = cam.basis.get_euler(); g.face(rad_to_deg(-b.x)*0.3, rad_to_deg(b.y)); g.pose()
				if mirror: mirror.follow(cam, Vector2(root.size), 0.6)
				RenderingServer.render_loop_enabled = true
				for i in 3: await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s.png" % [D, r[1]]); RenderingServer.render_loop_enabled = false
	quit()
