extends SceneTree
const K := 0.01
var L := OS.get_environment("S") + "/libro/"
var world: Node3D
var cam: Camera3D
var shut := float(OS.get_environment("SHUT"))
func fold(p: Vector3) -> Vector3:
	if shut <= 0.0: return p
	var low: float = minf(p.y, 0.32); p.y = low + (p.y - low) * maxf(0.0, 1.0 - shut / 50.0)
	return p.rotated(Vector3(0, 0, 1), deg_to_rad(shut) * signf(p.x))
func turned(n: Vector3, x: float) -> Vector3: return n.rotated(Vector3(0, 0, 1), deg_to_rad(shut) * signf(x))
func reach(sk: Skeleton3D, side: String, hand: Vector3) -> void:
	var up := sk.find_bone("arm" + side); var fo := sk.find_bone("fore" + side); var ha := sk.find_bone("hand" + side)
	var a := sk.get_bone_global_pose(up).origin; var l1 := a.distance_to(sk.get_bone_global_pose(fo).origin); var l2 := sk.get_bone_global_pose(fo).origin.distance_to(sk.get_bone_global_pose(ha).origin)
	var d := a.distance_to(hand); d = minf(d, (l1 + l2) * 0.99); var way := (hand - a).normalized(); var c := (l1 * l1 + d * d - l2 * l2) / (2.0 * d)
	var pole := Vector3(0.6 if side == "L" else -0.6, -1.0, -0.2); pole = (pole - way * pole.dot(way)).normalized()
	var el := a + way * c + pole * sqrt(maxf(0.0, l1 * l1 - c * c)); var wr := a + way * d
	for step in [[up, fo, el], [fo, ha, wr]]:
		var g: Transform3D = sk.get_bone_global_pose(step[0]); var now: Vector3 = (sk.get_bone_global_pose(step[1]).origin - g.origin).normalized(); var want: Vector3 = (step[2] - g.origin).normalized()
		sk.set_bone_global_pose(step[0], Transform3D(Basis(Quaternion(now, want)) * g.basis, g.origin))
func mesh_of(file: String, step: int, mat: Material) -> MeshInstance3D:
	var a := FileAccess.get_file_as_bytes(L + file).to_float32_array()
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(0, a.size(), step):
		st.set_normal(turned(Vector3(a[k+3], a[k+4], a[k+5]), a[k]))
		if step == 9: st.set_color(Color(a[k+6], a[k+7], a[k+8]))
		else: st.set_uv(Vector2(a[k+6], a[k+7]))
		st.add_vertex(fold(Vector3(a[k], a[k+1], a[k+2])))
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = mat; world.add_child(m); return m
func card(tex: Texture2D, at: Vector3, size: float, shader: String, eyes: Array = []) -> void:
	if shut > 20.0: return
	var q := MeshInstance3D.new(); var m := QuadMesh.new(); m.size = Vector2(size * tex.get_width() / tex.get_height(), size); m.center_offset = Vector3(0, size * 0.46, 0); q.mesh = m
	var sh := Shader.new(); sh.code = shader; var mat := ShaderMaterial.new(); mat.shader = sh; mat.set_shader_parameter("art", tex)
	mat.set_shader_parameter("eyes", eyes[0] if eyes.size() > 0 else Vector2(-1,-1)); mat.set_shader_parameter("eyes2", eyes[1] if eyes.size() > 1 else (eyes[0] if eyes.size() else Vector2(-1,-1)))
	q.material_override = mat; q.position = at; q.rotation_degrees.x = -22; world.add_child(q)
const EDGE := "float a = 0.0; for (int k = 0; k < 12; k++) { float t = float(k) * 0.5236; a = max(a, texture(art, UV + vec2(cos(t), sin(t)) * %s).a); } vec4 c = texture(art, UV); if (a < 0.5) discard; "
const ENEMY := "shader_type spatial; render_mode cull_disabled, specular_disabled; uniform sampler2D art : filter_linear_mipmap; uniform vec2 eyes; uniform vec2 eyes2; void fragment() { " + EDGE + " vec3 base = mix(vec3(0.34,0.24,0.36), vec3(0.075,0.045,0.095) + c.rgb * 0.07, step(0.5, c.a)); float e = min(length((UV - eyes)*vec2(1.0,1.0)), length(UV - eyes2)); ALBEDO = mix(base, vec3(0.0), step(e, 0.085)); EMISSION = vec3(1.0,0.10,0.12) * step(e, 0.062) * 1.3; ROUGHNESS = 1.0; }"
const PAPER := "shader_type spatial; render_mode cull_disabled, specular_disabled; uniform sampler2D art : source_color, filter_linear_mipmap; uniform vec2 eyes; uniform vec2 eyes2; void fragment() { " + EDGE + " ALBEDO = mix(vec3(0.50,0.44,0.35), c.rgb * 1.0, step(0.5, c.a)); ROUGHNESS = 1.0; }"
func _initialize() -> void:
	var part := OS.get_environment("SHOT")
	root.msaa_3d = Viewport.MSAA_4X
	world = Node3D.new(); root.add_child(world); await process_frame
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.012, 0.017, 0.022)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.42, 0.52, 0.66); env.ambient_light_energy = 0.36
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = env; world.add_child(we)
	var sun := SpotLight3D.new(); world.add_child(sun); sun.position = Vector3(-4.6, 6.0, 1.9); sun.look_at(Vector3(0.2, 0, 0.0)); sun.spot_angle = 44; sun.spot_range = 20; sun.light_energy = 6.6; sun.light_color = Color(1.0, 0.86, 0.70); sun.shadow_enabled = true; sun.shadow_blur = 1.2; sun.spot_attenuation = 0.9; sun.spot_angle_attenuation = 1.2; sun.shadow_bias = 0.09; sun.shadow_normal_bias = 1.6
	var pink := OmniLight3D.new(); pink.position = Vector3(0, 0.55, -1.79); pink.light_color = Color(1.0, 0.25, 0.6); pink.light_energy = 0.75; pink.omni_range = 1.2; world.add_child(pink)
	var solid := StandardMaterial3D.new(); solid.vertex_color_use_as_albedo = true; solid.vertex_color_is_srgb = true; solid.roughness = 1; solid.cull_mode = BaseMaterial3D.CULL_DISABLED; solid.metallic_specular = 0.12
	mesh_of("book.bin", 9, solid)
	var paper := StandardMaterial3D.new(); var im := Image.load_from_file(L + "page.png"); im.generate_mipmaps(); paper.albedo_texture = ImageTexture.create_from_image(im); paper.roughness = 1; paper.metallic_specular = 0.05; paper.cull_mode = BaseMaterial3D.CULL_DISABLED; paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mesh_of("page.bin", 8, paper)
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(L + "info.json"))
	var at := {"stones": Vector2(-123,-91), "oak": Vector2(131,-83), "bog": Vector2(-197,-3), "nest": Vector2(5,161)}
	var oak: Texture2D = load("res://art/moor/oak.png")
	card(oak, Vector3(1.31, info.tops.oak - 0.02, -0.90), 0.70, (PAPER % "0.006").replace("c.rgb * 1.0", "mix(vec3(0.13,0.10,0.10), vec3(1.0,0.85,0.5), step(0.6, c.g)*step(c.b,0.35)) + c.r*0.10"))
	var kinds := ["furetto_mascherato_1", "talpa_geode_1", "lumaca_1", "tartaruga_1"]
	var eyes: Resource = load("res://data/config/eyes.tres")
	var list := []
	for e in eyes.get("sprites"):
		if String(e.sprite.resource_path).get_file().get_basename().ends_with("_1") and e.eyes.size() > 0: list.append(e)
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for place in at:
		for k in 9:
			var a: float = k * TAU / 9.0 + rng.randf_range(-0.2, 0.2); var r: float = info.size[place] * (0.80 if k % 2 == 0 else 0.45)
			var e = list[(k * 3 + int(at[place].x)) % list.size()]
			var spots := []
			for v in e.eyes: spots.append(Vector2(v.x, v.y) / (Vector2(e.sprite.get_size()) if v.x > 1.5 else Vector2.ONE))
			card(e.sprite, Vector3(at[place].x * K + cos(a) * r, info.tops[place] + 0.005, at[place].y * K + sin(a) * r * 0.8 + 0.04), 0.19, ENEMY % "0.035", spots)
	# il domatore, un omino di carta
	var view: SubViewport = (load("res://scripts/ui/tamer_view.gd") as GDScript).new(); root.add_child(view); await process_frame
	var tc: Resource = load("res://data/classes/" + "strategist.tres") if ResourceLoader.exists("res://data/classes/strategist.tres") else null
	if tc == null:
		for f in DirAccess.get_files_at("res://data/classes"):
			if f.ends_with(".tres"): tc = load("res://data/classes/" + f)
	var look: Resource = (load("res://scripts/resources/tamer_look.gd") as GDScript).new()
	view.call("stand", look, tc)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for k in 8: await process_frame
	var pic := view.get_texture().get_image(); pic.generate_mipmaps()
	card(ImageTexture.create_from_image(pic), Vector3(info.me[0], info.me[1], info.me[2]), 0.52, PAPER % "0.012")
	# la nuvola del temporale, appesa a due fili
	var cloud := StandardMaterial3D.new(); cloud.albedo_color = Color(0.36, 0.42, 0.56); cloud.roughness = 1; cloud.cull_mode = BaseMaterial3D.CULL_DISABLED
	for n in 3:
		var pts := PackedVector2Array(); 
		for k in 40:
			var a := k * TAU / 40.0; pts.append(Vector2(cos(a) * 0.42, sin(a) * 0.13) * (1.0 + 0.16 * absf(sin(a * 3.5 + n))) * (1.0 - n * 0.16))
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in Geometry2D.triangulate_polygon(pts): st.set_normal(Vector3(0,-0.3,-1).normalized()); st.add_vertex(Vector3(pts[t].x, pts[t].y, 0))
		var c := MeshInstance3D.new(); c.mesh = st.commit(); c.material_override = cloud; c.visible = shut <= 0.0; c.position = Vector3(0.78 + n * 0.11 - 0.1, 0.86 + n * 0.05, 0.98 + n * 0.09); world.add_child(c)
	var bolt := StandardMaterial3D.new(); bolt.albedo_color = Color(1.0, 0.86, 0.4); bolt.emission_enabled = true; bolt.emission = Color(1.0, 0.8, 0.35); bolt.emission_energy_multiplier = 0.9; bolt.cull_mode = BaseMaterial3D.CULL_DISABLED
	for x in [0.60, 0.94]:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var z := PackedVector2Array([Vector2(0.03,0), Vector2(-0.05,-0.20), Vector2(0.0,-0.19), Vector2(-0.05,-0.42), Vector2(0.07,-0.14), Vector2(0.015,-0.15), Vector2(0.09,0)])
		for t in Geometry2D.triangulate_polygon(z): st.set_normal(Vector3(0,0,-1)); st.add_vertex(Vector3(z[t].x, z[t].y, 0))
		var b := MeshInstance3D.new(); b.mesh = st.commit(); b.material_override = bolt; b.visible = shut <= 0.0; b.position = Vector3(x, 0.80, 1.05); world.add_child(b)
	cam = Camera3D.new(); world.add_child(cam); cam.fov = 30
	var tilt := Basis(Vector3.RIGHT, -deg_to_rad(52.0)); cam.transform = Transform3D(tilt, Vector3(1.18, 0.0, 0.16) + tilt.z * 11.0); cam.current = true
	if shut > 0.0:
		var big := 13.0
		var body: Node3D = (load("res://scenes/tamer_model.tscn") as PackedScene).instantiate(); world.add_child(body)
		body.call("wear", tc.tamer_model, tc.tamer_cloth); body.call("face_now", Vector2(0, -1)); body.call("set_feet_light", Color.TRANSPARENT, 0.0, 0.0)
		for k in 4: await process_frame
		body.process_mode = Node.PROCESS_MODE_DISABLED
		var at_book := Vector3(0, 1.10, 0.40)
		body.scale = Vector3.ONE * big; body.position = Vector3(0, -at_book.y * big, at_book.z * big)
		var sk: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
		var head := sk.find_bone("head"); var g := sk.get_bone_global_pose(head); sk.set_bone_global_pose(head, Transform3D(Basis(Vector3.RIGHT, 0.42) * g.basis, g.origin))
		var half := 3.0 * cos(deg_to_rad(shut)) / big; var high := 3.0 * sin(deg_to_rad(shut)) / big
		reach(sk, "L", Vector3(half * 0.96, at_book.y + high * 0.9 - 0.02, at_book.z - 0.10)); reach(sk, "R", Vector3(-half * 0.96, at_book.y + high * 0.9 - 0.02, at_book.z - 0.10))
		var from: Array = str_to_var(OS.get_environment("EYE")); cam.fov = 38; cam.look_at_from_position(from[0], from[1])
	for k in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(L + ("libro.png" if shut <= 0.0 else "apre_%s.png" % OS.get_environment("NAME")))
	var spots := {}
	for k in [["stones",-1.23,-.91],["oak",1.31,-.83],["springs",-1.44,1.01],["tower",.05,.10],["ridge",1.51,1.06],["mill",1.97,.08],["bog",-1.97,-.03],["nest",.05,1.61],["lair",0.0,-1.79]]: spots[k[0]] = [cam.unproject_position(Vector3(k[1],0.25,k[2]+0.44)).x, cam.unproject_position(Vector3(k[1],0.25,k[2]+0.44)).y]
	var o := FileAccess.open(L + "spots.json", FileAccess.WRITE); o.store_string(JSON.stringify(spots)); o.close()
	quit()
