extends SceneTree
# Bozza usa e getta: l'hub, la conca con la cabina e quello che c'è dietro la porta.
var DIR := (get_script() as Script).resource_path.get_base_dir() + "/"
const SIZE := Vector2i(1920, 1080)
var OUT := ""
var tools: Dictionary = {}
var world: Node3D
var cam: Camera3D
var under: Camera3D
var mirror: SubViewport
var night := false
var rng := RandomNumberGenerator.new()
var shaders: Dictionary = {}
var tamers: Array = []

func _initialize() -> void: go.call_deferred()

func shader(n: String) -> Shader:
	if not shaders.has(n):
		var s := Shader.new(); s.code = FileAccess.get_file_as_string(DIR + n + ".gdshader"); shaders[n] = s
	return shaders[n]

func mat(n: String, p: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = shader(n)
	for k in p: m.set_shader_parameter(k, p[k])
	return m

# --- Mucchi di triangoli, uno per materiale e per pezzo
func tri(key: String, a: Vector3, b: Vector3, c: Vector3, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO) -> void:
	if not tools.has(key):
		var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); tools[key] = t
	var s: SurfaceTool = tools[key]
	var n := (c - a).cross(b - a).normalized()
	s.set_normal(n)
	s.set_uv(ua); s.add_vertex(a); s.set_uv(ub); s.add_vertex(b); s.set_uv(uc); s.add_vertex(c)

# a b c d in senso orario visti da fuori
func quad(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	tri(key, a, b, c, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)); tri(key, a, c, d, Vector2(0, 0), Vector2(1, 1), Vector2(0, 1))

func box(key: String, at: Vector3, size: Vector3, b := Basis.IDENTITY) -> void:
	var h := size * 0.5
	var p := []
	for k in 8: p.append(at + b * Vector3(h.x if k & 1 else -h.x, h.y if k & 2 else -h.y, h.z if k & 4 else -h.z))
	for f in [[6, 7, 5, 4], [3, 2, 0, 1], [7, 3, 1, 5], [2, 6, 4, 0], [2, 3, 7, 6], [4, 5, 1, 0]]:
		quad(key, p[f[0]], p[f[1]], p[f[2]], p[f[3]])

func tube(key: String, pts: Array, r: float, n := 6) -> void:
	for k in pts.size() - 1:
		var a: Vector3 = pts[k]; var c: Vector3 = pts[k + 1]
		var w := (c - a).normalized()
		var x := w.cross(Vector3.UP if absf(w.y) < 0.95 else Vector3.RIGHT).normalized(); var y := x.cross(w)
		for i in n:
			var s := TAU * i / n; var t := TAU * (i + 1) / n
			var u := (x * cos(s) + y * sin(s)) * r; var v := (x * cos(t) + y * sin(t)) * r
			quad(key, a + u, a + v, c + v, c + u)
			quad(key, a + v, a + u, c + u, c + v)

func cable(key: String, a: Vector3, b: Vector3, sag: float, r := 0.025) -> void:
	var p := []
	for k in 15:
		var t := k / 14.0
		p.append(a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
	tube(key, p, r, 4)

func rock(key: String, at: Vector3, size: Vector3, seed: int) -> void:
	var r := RandomNumberGenerator.new(); r.seed = seed
	var rings := []
	for j in 5:
		var ring := []
		var y := j / 4.0
		for i in 7:
			var a := TAU * (i + r.randf_range(-0.2, 0.2)) / 7.0 + j * 0.3
			var w := (1.0 - pow(y, 2.4) * 0.72) * r.randf_range(0.8, 1.1)
			ring.append(at + Vector3(cos(a) * w * size.x, (y - 0.12) * size.y * r.randf_range(0.93, 1.05), sin(a) * w * size.z))
		rings.append(ring)
	for j in 4:
		for i in 7: quad(key, rings[j + 1][i], rings[j + 1][(i + 1) % 7], rings[j][(i + 1) % 7], rings[j][i])
	var top := Vector3.ZERO
	for p in rings[4]: top += p / 7.0
	for i in 7: tri(key, rings[4][i], top + Vector3.UP * size.y * 0.05, rings[4][(i + 1) % 7])

func finish(mats: Dictionary, layer := 1) -> void:
	for key: String in tools:
		var m := MeshInstance3D.new(); m.mesh = tools[key].commit(); m.layers = layer
		var id := key.get_slice("/", 0); m.material_override = mats[id.trim_prefix("lit_")]
		if key.begins_with("lit") or key.begins_with("glass"): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(m)
	tools.clear()

func omni(at: Vector3, c: Color, e: float, r: float, shade := false) -> OmniLight3D:
	var l := OmniLight3D.new(); l.position = at; l.light_color = c; l.light_energy = e; l.omni_range = r; l.shadow_enabled = shade
	l.omni_attenuation = 1.2; l.shadow_bias = 0.06
	world.add_child(l); return l

func puff(at: Vector3, size: Vector2, tone: Color, shape := 0, b := Basis.IDENTITY) -> void:
	var m := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = size; m.mesh = q
	var s := mat("soft", {"tone": tone, "shape": shape}); m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.transform = Transform3D(b, at); world.add_child(m)

func mob(tex: String, tall: float, at: Vector3, tint: Color, flip := false) -> void:
	var s := Sprite3D.new(); s.texture = load("res://art/sprites/%s.png" % tex)
	var img: Image = s.texture.get_image(); var used := img.get_used_rect()
	s.pixel_size = tall / used.size.y
	s.centered = false
	s.offset = Vector2(-used.get_center().x if not flip else -(img.get_width() - used.get_center().x), -(img.get_height() - used.end.y))
	s.flip_h = flip; s.shaded = false; s.modulate = tint
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	s.position = at
	var way := cam.global_position - at; s.rotation.y = atan2(way.x, way.z)
	world.add_child(s)

func tamer(at: Vector3, way: Vector2, tones: Array, act := &"idle", feet := Color(0, 0, 0, 0)) -> Node3D:
	var t: TamerModel = (load("res://scenes/tamer_model.tscn") as PackedScene).instantiate()
	t.config = t.config.duplicate()
	t.config.tone_dark = tones[0]; t.config.tone_middle = tones[1]; t.config.tone_light = tones[2]
	t.config.rim_color = tones[3]; t.config.rim_strength = tones[4]
	t.config.feet_light = feet
	world.add_child(t); t.position = at; t.face_now(way)
	if act == &"walk": t.act(act, 1.15)
	tamers.append(t)
	return t

func tree(n: String, at: Vector3, s: float, turn: float, tint: Color) -> void:
	var t := (load("res://art/trees/%s.glb" % n) as PackedScene).instantiate() as Node3D
	t.position = at; t.scale = Vector3.ONE * s; t.rotation.y = turn
	for m: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
		var k := StandardMaterial3D.new(); k.albedo_texture = load("res://art/trees/%s_cloth.png" % n)
		k.albedo_color = tint; k.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; k.roughness = 1.0
		k.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; k.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.material_override = k
	world.add_child(t)

func env(ambient: Color, power: float, fog: Color, density: float) -> void:
	var w := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = fog
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = ambient; e.ambient_light_energy = power
	e.fog_enabled = density > 0.0; e.fog_light_color = fog; e.fog_density = density; e.fog_sky_affect = 0.0
	w.environment = e; world.add_child(w)

func begin() -> void:
	if world: world.queue_free(); await process_frame
	tamers.clear()
	world = Node3D.new(); root.add_child(world)
	cam = Camera3D.new(); world.add_child(cam); cam.current = true; cam.far = 400.0
	mirror = null

func aim(eye: Vector3, at: Vector3, fov: float, roll := 0.0) -> void:
	cam.fov = fov; cam.look_at_from_position(eye, at); cam.rotate_object_local(Vector3.BACK, deg_to_rad(roll))
	if mirror:
		var flip := Vector3(1, -1, 1); var o := cam.global_transform
		under.fov = fov; under.transform = Transform3D(Basis(o.basis.x * flip, -(o.basis.y * flip), o.basis.z * flip), o.origin * flip)

func shot(name: String, steps := 14) -> void:
	for i in steps: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")
	print("fatto ", name)

# --- La conca -------------------------------------------------------------------------------
var hills := FastNoiseLite.new()

func shore(a: float) -> float: # quanto è lontana la riva da quella parte
	return 7.4 + sin(a * 2.0 + 0.6) * 0.7 + sin(a * 5.0) * 0.35 + 2.2 * exp(-pow(wrapf(a + PI / 2, -PI, PI) / 0.35, 2.0)) * 1.4

func ground(x: float, z: float) -> float:
	var r := Vector2(x, z).length(); var a := atan2(z, x)
	var n := hills.get_noise_2d(x * 9.0, z * 9.0) * 0.28
	var out := (r - shore(a))
	var y := clampf(out * 0.30, -1.4, 0.35) + n * clampf(out * 0.4, 0.0, 1.0)
	y += maxf(out - 3.0, 0.0) * 0.11
	var isle := (2.35 + sin(a * 3.0) * 0.16 - r)
	return maxf(y, clampf(isle * 0.6, -1.4, 0.22))

func wall_radius(a: float) -> float:
	return 14.6 + sin(a * 3.0 + 1.0) * 1.3 + sin(a * 7.0) * 0.6

func basin(is_night: bool) -> void:
	night = is_night
	await begin()
	rng.seed = 7
	hills.seed = 4; hills.frequency = 0.04
	mirror = SubViewport.new(); mirror.size = SIZE; mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS; world.add_child(mirror)
	mirror.world_3d = root.find_world_3d()
	under = Camera3D.new(); mirror.add_child(under); under.current = true; under.cull_mask = 1; under.far = 400.0
	# Terreno
	var step := 0.6
	for i in range(-34, 34):
		for j in range(-34, 40):
			var p := []
			for c in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var x: float = (i + c[0]) * step; var z: float = (j + c[1]) * step
				x += hills.get_noise_2d(x * 40.0, z * 40.0) * 0.3; z += hills.get_noise_2d(x * 40.0 + 90.0, z * 40.0) * 0.3
				p.append(Vector3(x, ground(x, z), z))
			var chunk := "ground/%d_%d" % [floori(i / 12.0), floori(j / 12.0)]
			if maxf(maxf(p[0].y, p[1].y), maxf(p[2].y, p[3].y)) < -0.6: continue
			tri(chunk, p[0], p[1], p[2]); tri(chunk, p[0], p[2], p[3])
	# Pareti: a gradoni, aperte verso chi guarda
	var cuts := 84
	var levels := [[-0.6, 0.6], [0.0, 1.4], [0.3, 3.6], [1.5, 4.2], [1.9, 7.2], [3.3, 7.9], [3.7, 11.6], [5.6, 12.6], [12.0, 14.5]]
	var grid := []
	for i in cuts + 1:
		var a := TAU * (i % cuts) / cuts
		var open := smoothstep(0.55, 1.05, absf(wrapf(a - PI / 2 , -PI, PI)))
		var gap := exp(-pow(wrapf(a + PI / 2, -PI, PI) / 0.16, 2.0))
		var col := []
		for k in levels.size():
			var big := hills.get_noise_2d(cos(a) * 60.0 + k * 13.0, sin(a) * 60.0 + k * 31.0)
			var small := hills.get_noise_2d(i * 37.0, k * 61.0)
			var r: float = wall_radius(a) + levels[k][0] + big * 1.7 + small * 0.8 + gap * (1.2 if k > 2 else 0.3)
			var y: float = levels[k][1] * lerpf(0.04, 1.0, open) * (1.0 + big * 0.35) - gap * (1.6 if k > 5 else 0.0)
			col.append(Vector3(cos(a) * r, y, sin(a) * r))
		grid.append(col)
	for i in cuts:
		for k in levels.size() - 1:
			var key := "rock/%d" % (i / 14)
			var A: Vector3 = grid[i][k]; var B: Vector3 = grid[i + 1][k]; var C: Vector3 = grid[i + 1][k + 1]; var D: Vector3 = grid[i][k + 1]
			tri(key, D, C, B); tri(key, D, B, A)
	for k in 46:
		var a := rng.randf_range(0, TAU)
		var near := k < 22
		var r := shore(a) + rng.randf_range(-0.3, 0.7) if near else wall_radius(a) - rng.randf_range(0.2, 1.4)
		if absf(wrapf(a - PI / 2, -PI, PI)) < 0.45: continue
		var s := rng.randf_range(0.25, 0.75) if near else rng.randf_range(0.7, 1.7)
		var at := Vector3(cos(a) * r, 0, sin(a) * r); at.y = maxf(ground(at.x, at.z), -0.2)
		rock("rock/r%d" % (k / 8), at, Vector3(s, s * rng.randf_range(0.8, 1.6), s), k)
	for k in 5: rock("rock/f", Vector3([-2.6, -1.5, 1.7, 2.7, 0.3][k], -0.2, [-12.4, -11.6, -11.8, -12.5, -13.4][k]), Vector3.ONE * [1.1, 0.7, 0.8, 1.2, 0.9][k], 90 + k)
	# Cascata: due salti
	for f in [[12.6, 6.6, 1.55, 1.9, -17.4, -16.3], [6.8, -0.15, 1.9, 2.6, -15.9, -13.9]]:
		for i in 10:
			var x0 := lerpf(-1, 1, i / 10.0); var x1 := lerpf(-1, 1, (i + 1) / 10.0)
			for j in 6:
				var t0 := j / 6.0; var t1 := (j + 1) / 6.0
				var pt := func(x: float, t: float) -> Vector3:
					return Vector3(x * lerpf(f[2], f[3], t), lerpf(f[0], f[1], t), lerpf(f[4], f[5], 1.0 - pow(1.0 - t, 2.5)) + (1.0 - x * x) * 0.5)
				var a: Vector3 = pt.call(x0, t0); var b: Vector3 = pt.call(x1, t0); var c: Vector3 = pt.call(x1, t1); var d: Vector3 = pt.call(x0, t1)
				tri("fall", a, b, c, Vector2(i / 10.0, t0), Vector2((i + 1) / 10.0, t0), Vector2((i + 1) / 10.0, t1))
				tri("fall", a, c, d, Vector2(i / 10.0, t0), Vector2((i + 1) / 10.0, t1), Vector2(i / 10.0, t1))
	# Erba, fiori
	for k in 5200:
		var a := rng.randf_range(0, TAU); var r := shore(a) + pow(rng.randf(), 0.8) * 8.0 + 0.45
		var x := cos(a) * r; var z := sin(a) * r
		if k % 13 == 0: r = rng.randf_range(1.75, 2.3); x = cos(a) * r; z = sin(a) * r
		if r > wall_radius(a) - 0.5 and absf(wrapf(a - PI / 2, -PI, PI)) > 0.8: continue
		if absf(x - sin(z * 0.35) * 0.7) < 0.8 and z > 6.0: continue
		var at := Vector3(x, ground(x, z) - 0.03, z)
		if at.y < 0.05: continue
		var clump := hills.get_noise_2d(x * 22.0, z * 22.0)
		var tall := rng.randf_range(0.16, 0.36) + maxf(clump, 0.0) * 0.55
		for b in 4:
			var w := rng.randf_range(0, TAU); var out := Vector3(cos(w), 0, sin(w)); var side := Vector3(-out.z, 0, out.x) * 0.035
			var base := at + out * 0.06; var tip := base + out * tall * 0.45 + Vector3.UP * tall
			var key := ("grassb/" if (k + b) % 3 == 0 else "grass/") + str(int(a * 2.0))
			tri(key, base - side, tip, base + side); tri(key, base + side, tip, base - side)
		if clump > 0.05 and k % 4 == 0:
			var c := at + Vector3(0.05, tall * 1.05, 0.02); var s := 0.055
			box("flower/%d" % (k % 2), c, Vector3(s, s, s) * 1.5, Basis(Vector3(1, 1, 0).normalized(), 0.8))
	# Canne e ninfee
	for k in 26:
		var a := rng.randf_range(0, TAU); var r := shore(a) - rng.randf_range(0.7, 2.4)
		var c := Vector3(cos(a) * r, 0.012, sin(a) * r); var s := rng.randf_range(0.16, 0.34)
		if c.z < -7.0: continue
		for i in 7: tri("grassb/l", c, c + Vector3(cos(TAU * (i + 1) / 8.0), 0, sin(TAU * (i + 1) / 8.0)) * s, c + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * s)
		for i in 7: tri("grassb/l", c, c + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * s, c + Vector3(cos(TAU * (i + 1) / 8.0), 0, sin(TAU * (i + 1) / 8.0)) * s)
	bridge(); cabin()
	var dark := 0.42 if night else 1.0
	finish({"ground": mat("paint", {"kind": 1}), "rock": mat("paint", {"kind": 0}), "fall": mat("fall", {"shine": 0.40 if night else 1.0}),
		"grass": mat("paint", {"kind": 12, "tint": Color("5f8a34")}), "grassb": mat("paint", {"kind": 12, "tint": Color("3f6d2c")}),
		"flower": mat("paint", {"kind": 8, "tint": Color("f3e3a0"), "glow": 0.25}),
		"brick": mat("paint", {"kind": 2}), "tin": mat("paint", {"kind": 3}), "iron": mat("paint", {"kind": 10}), "wood": mat("paint", {"kind": 6}),
		"slab": mat("paint", {"kind": 5}), "door": mat("paint", {"kind": 7, "tint": Color("a8440f"), "glow": 0.10}),
		"dark": mat("paint", {"kind": 8, "tint": Color("0a0d0b")}), "glass": mat("paint", {"kind": 13, "tint": Color("e08a26"), "glow": 0.75}),
		"sick": mat("paint", {"kind": 13, "tint": Color("9be33a"), "glow": 0.55}), "lit": mat("paint", {"kind": 8, "tint": Color("d8ff9a"), "glow": 2.2})})
	# Acqua
	var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(34, 34); w.mesh = pm; w.layers = 2
	w.material_override = mat("water", {"mirror": mirror.get_texture(), "shine": 0.28 if night else 1.0}); w.cast_shadow = 0
	world.add_child(w)
	# Alberi
	var leaf := Color(0.72, 0.78, 0.62) if night else Color(1.25, 1.3, 1.0)
	for t in [["willow", -7.6, -6.6, 1.65, 0.4], ["umbrella", 9.4, -4.2, 1.5, 1.0], ["round", -11.0, 1.2, 1.5, 2.0], ["tall", 10.9, 1.8, 1.45, 0.3], ["bushy", 7.4, -8.4, 1.1, 0.0], ["gnarled", -10.6, -3.2, 1.35, 2.6], ["bushy", -9.0, 5.4, 1.0, 1.0], ["willow", 12.0, 6.0, 1.7, 2.0]]:
		tree(t[0], Vector3(t[1], ground(t[1], t[2]) + 0.05, t[2]), t[3], t[4], leaf)
	for t in [["tall", -8.0, -17.5, 1.5], ["round", 8.5, -17.2, 1.5], ["umbrella", -15.0, -12.0, 1.6], ["tall", 15.5, -11.0, 1.5], ["round", -4.4, -19.4, 1.3], ["bushy", 4.6, -19.0, 1.5]]:
		tree(t[0], Vector3(t[1], 12.0, t[2]), t[3], t[1], leaf)
	# Cielo
	var s := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 200; sp.height = 400; s.mesh = sp; s.cast_shadow = 0
	if night: s.material_override = mat("sky", {"low": Color("1e3a3d"), "mid": Color("12262f"), "high": Color("070f17"), "cloud": Color("2a4242"), "stars": 1.0, "cover": 0.5, "moon_way": Vector3(-0.52, 0.40, -1.0)})
	else: s.material_override = mat("sky", {"low": Color("f7dda0"), "mid": Color("a9cfc0"), "high": Color("5c9fae"), "cloud": Color("fff0cf"), "cover": 0.44})
	world.add_child(s)
	var sun := DirectionalLight3D.new(); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 70; sun.shadow_bias = 0.05
	sun.look_at_from_position(Vector3(-9, 13, 3.5) if not night else Vector3(-10, 14, -5), Vector3.ZERO); world.add_child(sun)
	if night:
		sun.light_color = Color("8fb5b8"); sun.light_energy = 0.75
		env(Color("4a7b80"), 0.8, Color("16292e"), 0.012)
	else:
		sun.light_color = Color("ffe1a6"); sun.light_energy = 2.5
		env(Color("9cc4c4"), 0.75, Color("d9dcb4"), 0.007)
	omni(Vector3(-0.1, 2.5, 2.3), Color("8ff03c"), 3.0 if night else 0.5, 5.5 if night else 2.5, false)
	omni(Vector3(1.6, 3.6, 0.35), Color("ff9b34"), 5.0 if night else 0.8, 7.0 if night else 3.0)
	omni(Vector3(0.45, 3.75, 1.7), Color("ff9b34"), 4.0 if night else 0.6, 6.5 if night else 3.0)
	for k in 7: puff(Vector3(rng.randf_range(-3.5, 3.5), rng.randf_range(0.3, 2.0), -12.4 + k * 0.2), Vector2(5, 3.2), Color(0.9, 0.97, 0.92, 0.10 if night else 0.26))
	if not night:
		for k in 5: puff(Vector3(-7.0 + k * 2.6, 7.5, -7.5 + k * 0.9), Vector2(1.6 + (k % 3) * 0.7, 17), Color(1.0, 0.93, 0.68, 0.13), 1, Basis(Vector3.BACK, -0.62))

func bridge() -> void:
	for k in 13:
		var z := 2.0 + k * 0.48
		box("wood", Vector3(sin(k * 2.3) * 0.05, 0.27 - absf(k - 6) * 0.004, z), Vector3(1.05 + sin(k * 1.7) * 0.08, 0.07, 0.40), Basis(Vector3.UP, sin(k * 5.1) * 0.05))
	for z in [2.6, 4.6, 6.6]:
		for x in [-0.52, 0.52]: box("iron", Vector3(x, 0.05, z), Vector3(0.09, 0.95, 0.09))

func window(at: Vector3, w: float, t: float, b: Basis, glass: String) -> void:
	box(glass, at + b * Vector3(0, 0, 0.005), Vector3(w, t, 0.03), b)
	for x in [-0.5, 0.0, 0.5]: box("iron", at + b * Vector3(x * w, 0, 0.03), Vector3(0.05, t + 0.06, 0.05), b)
	for y in [-0.5, 0.12, 0.5]: box("iron", at + b * Vector3(0, y * t, 0.03), Vector3(w + 0.06, 0.05, 0.05), b)
	box("slab", at + b * Vector3(0, -t * 0.5 - 0.06, 0.08), Vector3(w + 0.2, 0.07, 0.2), b)

func cabin() -> void:
	var F := Basis.IDENTITY; var R := Basis(Vector3.UP, PI / 2); var L := Basis(Vector3.UP, -PI / 2)
	box("slab", Vector3(0, 0.22, 0), Vector3(3.0, 0.3, 2.9))
	box("slab", Vector3(0, 0.30, 1.55), Vector3(1.3, 0.16, 0.6))
	box("brick", Vector3(0, 1.75, 0), Vector3(2.1, 2.8, 2.0))
	box("slab", Vector3(0, 3.18, 0), Vector3(2.22, 0.12, 2.12))
	box("tin", Vector3(0.06, 4.05, -0.02), Vector3(1.98, 1.65, 1.9), Basis(Vector3.BACK, -0.025))
	# Tetto storto
	box("tin", Vector3(0.05, 5.02, 0.05), Vector3(2.55, 0.09, 2.6), Basis(Vector3.RIGHT, 0.14) * Basis(Vector3.BACK, -0.05))
	box("iron", Vector3(-0.45, 5.3, -0.5), Vector3(0.75, 0.65, 0.75))
	tube("iron", [Vector3(0.75, 4.9, -0.6), Vector3(0.75, 6.4, -0.6)], 0.07); box("tin", Vector3(0.75, 6.42, -0.6), Vector3(0.32, 0.06, 0.32))
	# Antenna
	tube("iron", [Vector3(-0.8, 4.9, 0.6), Vector3(-0.82, 7.2, 0.6)], 0.03, 4)
	for k in 4: tube("iron", [Vector3(-1.2 + k * 0.05, 6.4 + k * 0.22, 0.6), Vector3(-0.42 - k * 0.05, 6.4 + k * 0.22, 0.6)], 0.018, 4)
	# Porta arancione, con la luce malata sopra
	box("iron", Vector3(-0.2, 1.42, 1.0), Vector3(1.12, 2.16, 0.1)); box("door", Vector3(-0.2, 1.39, 1.05), Vector3(0.94, 1.98, 0.07))
	box("dark", Vector3(-0.2, 2.02, 1.09), Vector3(0.44, 0.24, 0.02)); box("lit/k", Vector3(0.14, 1.32, 1.11), Vector3(0.05, 0.12, 0.05))
	box("iron", Vector3(-0.2, 2.78, 1.12), Vector3(0.9, 0.09, 0.24)); box("lit", Vector3(-0.2, 2.72, 1.16), Vector3(0.74, 0.06, 0.09))
	# Finestre: una sola calda
	window(Vector3(0.45, 4.05, 0.95), 0.72, 0.86, F, "glass"); window(Vector3(1.075, 3.95, 0.1), 0.8, 0.9, R, "glass/r")
	if night: # qualcuno, dietro il vetro
		var o := Vector3(0.56, 3.62, 0.985); var line := []
		for q in [[-0.24, 0], [-0.22, 0.17], [-0.15, 0.24], [-0.05, 0.28], [-0.05, 0.31], [-0.095, 0.36], [-0.105, 0.44], [-0.07, 0.52], [0, 0.555], [0.07, 0.52], [0.105, 0.44], [0.095, 0.36], [0.05, 0.31], [0.05, 0.28], [0.15, 0.24], [0.22, 0.17], [0.24, 0]]: line.append(o + Vector3(q[0], q[1], 0))
		for q in line.size() - 1:
			var m := o + Vector3(0, clampf((line[q].y + line[q + 1].y) * 0.5 - o.y, 0.0, 0.43), 0)
			tri("dark/w", m, line[q], line[q + 1]); tri("dark/w", m, line[q + 1], line[q])
		quad("dark/w", o + Vector3(-0.2, 0.18, 0), o + Vector3(0.2, 0.18, 0), o + Vector3(0.24, 0, 0), o + Vector3(-0.24, 0, 0)); quad("dark/w", o + Vector3(-0.06, 0.45, 0), o + Vector3(0.06, 0.45, 0), o + Vector3(0.08, 0.1, 0), o + Vector3(-0.08, 0.1, 0))
	window(Vector3(-0.98, 4.0, 0.1), 0.8, 0.9, L, "dark"); window(Vector3(-0.5, 4.05, 0.95), 0.5, 0.86, F, "dark")
	window(Vector3(1.06, 1.95, -0.3), 0.55, 0.75, R, "sick")
	# Condizionatore, tubi, scala, cavi
	box("slab", Vector3(1.32, 2.75, 0.45), Vector3(0.5, 0.56, 0.85)); box("dark", Vector3(1.58, 2.75, 0.45), Vector3(0.02, 0.4, 0.4))
	tube("iron", [Vector3(-1.14, 0.3, 0.86), Vector3(-1.14, 3.1, 0.86), Vector3(-1.05, 3.4, 0.9), Vector3(-1.05, 4.9, 0.9)], 0.07)
	tube("iron", [Vector3(0.95, 3.1, 1.1), Vector3(0.95, 2.4, 1.1), Vector3(0.75, 2.3, 1.1), Vector3(0.75, 0.4, 1.1)], 0.035)
	for x in [-0.22, 0.22]: tube("iron", [Vector3(-1.2, 0.3, -0.45 + x), Vector3(-1.2, 5.2, -0.45 + x)], 0.03, 4)
	for k in 14: tube("iron", [Vector3(-1.2, 0.6 + k * 0.33, -0.67), Vector3(-1.2, 0.6 + k * 0.33, -0.23)], 0.022, 4)
	box("iron", Vector3(0.62, 1.55, 1.05), Vector3(0.34, 0.5, 0.12))
	cable("iron", Vector3(-0.8, 6.9, 0.6), Vector3(-15.5, 9.5, -8.0), 1.7); cable("iron", Vector3(-0.8, 6.6, 0.6), Vector3(-16.0, 8.0, -4.0), 2.0)
	cable("iron", Vector3(0.9, 5.0, 0.3), Vector3(15.5, 11.5, -9.5), 2.4); cable("iron", Vector3(0.9, 4.9, 0.6), Vector3(16.5, 8.4, -3.0), 1.9)
	cable("iron", Vector3(0.75, 6.2, -0.6), Vector3(6.5, 12.6, -17.0), 1.3)

const DAY := [Color(0.50, 0.55, 0.52), Color(0.95, 0.92, 0.80), Color(1.45, 1.32, 1.05), Color(1.0, 0.88, 0.6), 1.2]
const DARK := [Color(0.30, 0.40, 0.42), Color(0.55, 0.68, 0.66), Color(0.95, 1.05, 0.85), Color(0.75, 1.0, 0.5), 1.3]

func outside() -> void:
	for n in ([true] if OS.get_cmdline_user_args().size() > 2 else [false, true]):
		await basin(n)
		var tag := "notte" if n else "giorno"
		var tint := Color(0.52, 0.62, 0.68) if n else Color(1.0, 0.98, 0.92)
		aim(Vector3(4.4, 3.9, 17.6), Vector3(0.1, 3.75, 0), 46)
		tamer(Vector3(0.15, ground(0.15, 9.4) + 0.02, 9.4), Vector2(-0.03, -1), DARK if n else DAY, &"walk")
		var g := func(x: float, z: float) -> Vector3: return Vector3(x, ground(x, z) - 0.02, z)
		mob("furetto_mascherato_1", 0.95, g.call(-1.7, 9.2), tint, true)
		mob("talpa_geode_1", 1.05, g.call(-5.6, 6.9), tint)
		mob("lumaca_felce_1", 1.0, g.call(5.3, 6.6), tint, false)
		mob("lemure_1", 1.15, g.call(-7.4, 3.8), tint, true)
		mob("tartaruga_cyborg_1", 0.95, g.call(8.0, 3.9), tint)
		mob("medusa_ciclope_1", 1.0, Vector3(4.6, 0.35, 1.0), tint)
		mob("colibri_vortice_1", 0.8, Vector3(3.0, 3.3, 5.2), tint)
		mob("cervo_1", 1.5, g.call(-8.3, -2.8), tint, true)
		mob("coniglio_1", 0.8, g.call(3.4, 8.3), tint)
		await shot("conca_" + tag)
		aim(Vector3(-2.5, 1.25, 8.1), Vector3(0.45, 2.75, 0), 50)
		await shot("cabina_" + tag, 6)
	quit()

# --- Dietro la porta: il corridoio ----------------------------------------------------------
const WORLDS := [ # lato, colore della luce, quello che esce da sotto, colore di quello che esce
	[-1, "9fb7a0", "grass"], [1, "ffb35c", "sand"], [-1, "3fc9b0", "water"], [1, "a6d957", "roots"], [-1, "ff5a24", "ember"], [1, "d7e6ea", "snow"], [-1, "ffe04a", "none"], [1, "d8c7a0", "none"]]
const BAY := 3.3

func corridor() -> void:
	await begin(); rng.seed = 3; hills.seed = 9; hills.frequency = 0.05
	var W := 1.75; var H := 3.7; var N := 11
	for b in range(-2, N):
		var z0 := -b * BAY; var z1 := z0 - BAY; var c := "/%d" % b
		quad("floor" + c, Vector3(-W, 0, z1), Vector3(W, 0, z1), Vector3(W, 0, z0), Vector3(-W, 0, z0))
		for side in [-1, 1]:
			var which := (b * 2 + (0 if side < 0 else 1))
			var has: bool = b >= 0 and posmod(b, 1) == 0
			var zc := z0 - BAY * (0.42 if side < 0 else 0.72)
			var dw := 0.62; var dh := 2.35
			var x: float = W * side
			var strip := func(za: float, zb: float, ya: float, yb: float) -> void:
				if side < 0: quad("tile" + c, Vector3(x, yb, za), Vector3(x, yb, zb), Vector3(x, ya, zb), Vector3(x, ya, za))
				else: quad("tile" + c, Vector3(x, yb, zb), Vector3(x, yb, za), Vector3(x, ya, za), Vector3(x, ya, zb))
			if has:
				strip.call(z0, zc + dw, 0, H + 3.4); strip.call(zc - dw, z1, 0, H + 3.4); strip.call(zc + dw, zc - dw, dh, H + 3.4)
				portal(which, side, x, zc, dw, dh, c)
			else: strip.call(z0, z1, 0, H + 3.4)
			# Travi e tubi
			box("iron" + c, Vector3(x - side * 0.07, (H + 3) * 0.5, z0), Vector3(0.14, H + 3, 0.16))
			tube("iron" + c, [Vector3(x - side * 0.12, H - 0.5, z0), Vector3(x - side * 0.12, H - 0.5, z1)], 0.055, 5)
			if side > 0: tube("iron" + c, [Vector3(x - 0.13, H - 0.72, z0), Vector3(x - 0.13, H - 0.72, z1)], 0.035, 5)
		# Il soffitto è una rete, e sopra c'è ancora corridoio
		for y in [H]: for s in [0.0]:
			box("iron" + c, Vector3(0, y, z0), Vector3(W * 2, 0.16, 0.14)); box("iron" + c, Vector3(0, y + 0.03, z0 - BAY * 0.5), Vector3(W * 2, 0.07, 0.07))
		for k in 15:
			var u := -W + k * 0.25
			for d in [-1, 1]:
				var p := Vector3(u, H + 0.02, z0); var q := Vector3(u + d * BAY * 0.55, H + 0.02, z1)
				if d > 0 and q.x > W: q = p.lerp(q, (W - p.x) / (q.x - p.x))
				if d < 0 and q.x < -W: q = p.lerp(q, (-W - p.x) / (q.x - p.x))
				tube("mesh" + c, [p, q], 0.009, 3)
		for k in 7:
			for d in [-1, 1]:
				var z := z0 - k * 0.47
				var p := Vector3(-W * d, H + 0.02, z); var q := p + Vector3(d * (z - z1) * 0.55, 0, z1 - z)
				if absf(q.x) > W: q = p.lerp(q, (W * 2) / absf(q.x - p.x))
				tube("mesh" + c, [p, q], 0.009, 3)
		quad("tile" + c, Vector3(-W, H + 3.3, z0), Vector3(W, H + 3.3, z0), Vector3(W, H + 3.3, z1), Vector3(-W, H + 3.3, z1))
		# Sopra la rete qualcuno ha lasciato delle luci; sotto, lampadine nude
		if posmod(b, 2) == 0 and b >= 0:
			var warm := b == 0 or b == 6
			tube("iron" + c, [Vector3(0.15, H, z0 - 1.3), Vector3(0.15, H - 0.55, z0 - 1.3)], 0.012, 3)
			box("lit" + c, Vector3(0.15, H - 0.62, z0 - 1.3), Vector3(0.09, 0.13, 0.09))
			omni(Vector3(0.15, H - 0.7, z0 - 1.3), Color("e6d9a0"), 2.0, 7.0, b == 0)
		if posmod(b, 3) == 1: omni(Vector3(0.3, H + 2.2, z0 - 1.0), Color("ff7a3a"), 2.4, 5.0)
	# In fondo: una porta sola, imbottita, con una luce che non è di nessuno
	var ze := -N * BAY
	quad("pad", Vector3(-W, 7, ze), Vector3(W, 7, ze), Vector3(W, 0, ze), Vector3(-W, 0, ze))
	box("dark", Vector3(0, 1.25, ze + 0.05), Vector3(1.15, 2.5, 0.05)); box("lit/end", Vector3(0, 2.75, ze + 0.1), Vector3(0.7, 0.07, 0.07))
	omni(Vector3(0, 2.4, ze + 1.2), Color("c9d6cf"), 2.2, 5.0)
	finish(inner_mats())
	env(Color("85785c"), 0.62, Color("1c120c"), 0.03)
	var tones := [Color(0.36, 0.33, 0.30), Color(0.74, 0.66, 0.54), Color(1.15, 1.0, 0.78), Color(1.0, 0.75, 0.42), 1.0]
	aim(Vector3(0.62, 1.55, 2.6), Vector3(-0.12, 1.72, -5), 62, -2.5)
	tamer(Vector3(0.32, 0.02, -2.3), Vector2(-0.12, -1), tones, &"walk")
	mob("furetto_mascherato_1", 0.8, Vector3(-0.55, 0.0, -2.1), Color(0.78, 0.70, 0.60), true)
	await shot("corridoio")
	quit()

func inner_mats() -> Dictionary:
	return {"tile": mat("paint", {"kind": 4}), "floor": mat("paint", {"kind": 11}), "iron": mat("paint", {"kind": 10}), "mesh": mat("paint", {"kind": 10}),
		"dark": mat("paint", {"kind": 8, "tint": Color("070605")}), "lit": mat("paint", {"kind": 8, "tint": Color("ffeeb0"), "glow": 1.6}),
		"door": mat("paint", {"kind": 7, "tint": Color("6b5a3c")}), "orange": mat("paint", {"kind": 7, "tint": Color("a8440f"), "glow": 0.08}), "pad": mat("paint", {"kind": 5}),
		"brick": mat("paint", {"kind": 9}), "red": mat("paint", {"kind": 2}), "slab": mat("paint", {"kind": 5}), "tin": mat("paint", {"kind": 3}), "wood": mat("paint", {"kind": 6}),
		"grass": mat("paint", {"kind": 12, "tint": Color("56803a")}), "root": mat("paint", {"kind": 12, "tint": Color("57431f")}), "leaf": mat("paint", {"kind": 12, "tint": Color("6fa032")}),
		"sand": mat("paint", {"kind": 12, "tint": Color("8a5a2c")}), "snow": mat("paint", {"kind": 12, "tint": Color("cfdcdd")}), "coal": mat("paint", {"kind": 12, "tint": Color("241a17")}),
		"hot": mat("paint", {"kind": 8, "tint": Color("ff5a1c"), "glow": 1.0}), "wet": mat("paint", {"kind": 13, "tint": Color("2b8f86"), "glow": 0.15}),
		"glass": mat("paint", {"kind": 13, "tint": Color("e08a26"), "glow": 0.7}), "glassr": mat("paint", {"kind": 13, "tint": Color("b02a1c"), "glow": 0.5}), "glassw": mat("paint", {"kind": 13, "tint": Color("d9cfa8"), "glow": 0.45}), "sick": mat("paint", {"kind": 13, "tint": Color("86c832"), "glow": 0.4}),
		"moor": mat("paint", {"kind": 8, "tint": Color("8ea690"), "glow": 0.35}), "canyon": mat("paint", {"kind": 8, "tint": Color("f0a452"), "glow": 0.4}), "lake": mat("paint", {"kind": 8, "tint": Color("37b09d"), "glow": 0.35}), "wood2": mat("paint", {"kind": 8, "tint": Color("93bf4b"), "glow": 0.35}), "fire": mat("paint", {"kind": 8, "tint": Color("ff5a24"), "glow": 0.5}), "ice": mat("paint", {"kind": 8, "tint": Color("cfe2e6"), "glow": 0.35})}

# Una porta socchiusa, il suo mondo dietro e quello che ne esce.
func portal(which: int, side: int, x: float, zc: float, dw: float, dh: float, c: String) -> void:
	var out := Vector3(-side, 0, 0)
	for s in [-1, 1]: box("iron" + c, Vector3(x, dh * 0.5, zc + s * (dw + 0.04)), Vector3(0.26, dh, 0.1))
	box("iron" + c, Vector3(x, dh + 0.05, zc), Vector3(0.26, 0.12, dw * 2 + 0.2))
	var open: bool = which < 6
	var sheet: String = ["moor", "canyon", "lake", "wood2", "fire", "ice"][which] if open else "dark"
	if not open:
		box("dark" + c, Vector3(x + side * 0.12, dh * 0.5, zc), Vector3(0.02, dh, dw * 2))
		box("door" + c, Vector3(x + side * 0.03, dh * 0.5, zc), Vector3(0.07, dh, dw * 2)); 
		if which % 3 == 0:
			for k in 3: box("wood" + c, Vector3(x - side * 0.05, 0.7 + k * 0.6, zc), Vector3(0.05, 0.16, dw * 2.3), Basis(Vector3.RIGHT, 0.12 * (k - 1.3)))
		return
	box("glassx" + sheet + c if false else "lit_" + sheet + c, Vector3(x + side * 1.1, dh * 0.5, zc), Vector3(0.02, dh + 1.4, dw * 5))
	for s in [-1, 1]: box("lit_" + sheet + c, Vector3(x + side * 0.55, dh * 0.5 + 0.4, zc + s * dw * 1.02), Vector3(0.9, dh + 1.2, 0.03))
	# L'anta, aperta verso il corridoio
	var hinge := Vector3(x, 0, zc - dw); var swing := Basis(Vector3.UP, -side * (0.95 if which % 2 == 0 else 0.62))
	box("door" + c, hinge + swing * Vector3(0, dh * 0.5, dw), Vector3(0.07, dh - 0.04, dw * 2), swing)
	var col := Color(WORLDS[which][1])
	omni(Vector3(x - side * 0.1, 1.75, zc + 0.1), col, 1.5, 4.2)
	var at := Vector3(x, 0, zc)
	match WORLDS[which][2]:
		"grass":
			for k in 330:
				var d := pow(rng.randf(), 1.7) * 1.7; var p := at + out * (d - 0.35) + Vector3(0, 0, rng.randf_range(-0.55, 0.8) * (1.0 + d * 0.3))
				var tall := rng.randf_range(0.12, 0.42) * (1.15 - d * 0.5); var a := rng.randf_range(0, TAU); var u := Vector3(cos(a), 0, sin(a))
				var w := Vector3(-u.z, 0, u.x) * 0.022
				tri("grass" + c, p - w, p + u * tall * 0.4 + Vector3.UP * tall, p + w); tri("grass" + c, p + w, p + u * tall * 0.4 + Vector3.UP * tall, p - w)
		"sand", "snow":
			var key: String = WORLDS[which][2]
			for i in 9: for j in 8:
				var f := func(a: int, b: int) -> Vector3:
					var u := a / 9.0; var v := b / 8.0 * 2.0 - 1.0
					return at + out * (u * 1.5 - 0.5) + Vector3(0, maxf(0.62 * pow(1.0 - u, 1.6) * (1.0 - v * v * 0.6) + hills.get_noise_2d(a * 50.0, b * 50.0) * 0.12 * (1.0 - u) - 0.05 * u, -0.02), v * (0.62 + u * 0.45))
				var A: Vector3 = f.call(i, j); var B: Vector3 = f.call(i + 1, j); var C: Vector3 = f.call(i + 1, j + 1); var D: Vector3 = f.call(i, j + 1)
				for t in [[A, B, C], [A, C, D], [A, C, B], [A, D, C]]:
					if (t[2] - t[0]).cross(t[1] - t[0]).y > 0: tri(key + c, t[0], t[1], t[2])
		"water":
			var last := []
			for i in 15:
				var a := TAU * i / 14.0; last.append(at + out * 0.75 + Vector3(cos(a) * 1.15, 0.014, sin(a) * 1.25) * (1.0 + hills.get_noise_2d(i % 14 * 70.0, 3.0) * 0.7))
			for i in 14: tri("wet" + c, at + out * 0.75 + Vector3.UP * 0.014, last[i], last[i + 1])
		"roots":
			for k in 9:
				var p := [at + Vector3(side * 0.3, rng.randf_range(0.0, 2.0), rng.randf_range(-0.5, 0.5))]
				var w := (out + Vector3(0, -0.1, rng.randf_range(-1.6, 1.6))).normalized()
				for i in 8:
					w = (w + Vector3(rng.randf_range(-0.4, 0.4), -0.35 if p[-1].y > 0.1 else 0.0, rng.randf_range(-0.4, 0.4))).normalized()
					var q: Vector3 = p[-1] + w * 0.26; q.y = maxf(q.y, 0.03); q.x = clampf(q.x, -1.7, 1.7) if i > 1 else q.x
					p.append(q)
				tube("root" + c, p, 0.045 - k * 0.002, 5)
				for i in range(2, 9, 2):
					var u: Vector3 = p[i]; box("leaf" + c, u + Vector3(0, 0.07, 0), Vector3(0.12, 0.02, 0.07), Basis(Vector3(0.3, 1, 0.2).normalized(), i * 1.7 + k))
		"ember":
			for k in 26:
				var d := pow(rng.randf(), 1.4) * 1.3; var s := rng.randf_range(0.05, 0.15)
				rock(("hot" if k % 3 == 0 else "coal") + c, at + out * (d - 0.2) + Vector3(0, 0.0, rng.randf_range(-0.6, 0.6)), Vector3.ONE * s, k)

# --- Dietro la porta: il cortile -------------------------------------------------------------
func courtyard() -> void:
	await begin(); rng.seed = 11; hills.seed = 9; hills.frequency = 0.05
	var R := 5.6; var FL := 3.0; var N := 6
	quad("floor", Vector3(-R, 0, -R), Vector3(R, 0, -R), Vector3(R, 0, R), Vector3(-R, 0, R))
	var n := 0
	for w in 4:
		var B := Basis(Vector3.UP, w * PI / 2)
		var key := ("brick/%d" if w != 1 else "red/%d")
		for f in N:
			var y := f * FL
			quad(key % (w * 10 + f / 2), B * Vector3(-R, y + FL, -R), B * Vector3(R, y + FL, -R), B * Vector3(R, y, -R), B * Vector3(-R, y, -R))
			box("slab/%d" % w, B * Vector3(0, y + FL - 0.05, -R + 0.05), Vector3(R * 2, 0.12, 0.12), B)
			for k in 4:
				var x := -3.6 + k * 2.4
				if f == 0 or (f <= 3 and k in [1, 2]): continue
				var r := rng.randf()
				var g := "dark"
				if r < 0.24: g = "glass"
				elif r < 0.33: g = "glassr"
				elif r < 0.40: g = "glassw"
				elif r < 0.44: g = "sick"
				window(B * Vector3(x, y + 1.55, -R + 0.02), 0.85, 1.35, B, g + "/%d" % w)
				if g == "glass" and f < 5: omni(B * Vector3(x, y + 1.5, -R + 0.7), Color("ff9b34"), 0.9, 2.6)
			# Ballatoi con le porte dei mondi
			if f < 4 and w in [0, 1, 3]:
				if f > 0:
					box("tin/%d" % (w * 10 + f), B * Vector3(0, y - 0.03, -R + 0.65), Vector3(R * 2 if w == 0 else R * 2 - 0.0, 0.07, 1.25), B)
					for q in [0.45, 0.95]: tube("iron/%d" % (w * 10 + f), [B * Vector3(-R + 1.2, y + q, -R + 1.25), B * Vector3(R - 1.2, y + q, -R + 1.25)], 0.028, 4)
					for q in 9: tube("iron/%d" % (w * 10 + f), [B * Vector3(-R + 1.2 + q * 0.975, y, -R + 1.25), B * Vector3(-R + 1.2 + q * 0.975, y + 0.95, -R + 1.25)], 0.022, 4)
				for k in 2:
					var x := -1.2 + k * 2.4
					var sheet: String = ["moor", "canyon", "lake", "wood2", "fire", "ice"][n % 6]
					var is_open := n < 6 or n == 9
					box("iron/%d" % (w * 10 + f), B * Vector3(x, y + 1.13, -R + 0.03), Vector3(1.16, 2.26, 0.1), B)
					if is_open:
						box("lit_" + sheet + "/%d" % n, B * Vector3(x + 0.18, y + 1.08, -R + 0.09), Vector3(0.62, 2.08, 0.02), B)
						box("door/%d" % n, B * Vector3(x - 0.36, y + 1.08, -R + 0.42), Vector3(0.82, 2.06, 0.06), B * Basis(Vector3.UP, 1.05))
						omni(B * Vector3(x + 0.25, y + 1.1, -R + 0.8), Color(WORLDS[n % 6][1]), 1.4, 3.4)
					else: box("door/%d" % n, B * Vector3(x, y + 1.08, -R + 0.08), Vector3(0.98, 2.06, 0.06), B)
					n += 1
		tube("iron/p%d" % w, [B * Vector3(-R + 0.35, 0, -R + 0.15), B * Vector3(-R + 0.35, N * FL, -R + 0.15)], 0.09, 6)
		tube("iron/p%d" % w, [B * Vector3(R - 0.7, 0, -R + 0.12), B * Vector3(R - 0.7, N * FL, -R + 0.12)], 0.05, 5)
	# Scale a pioli da un piano all'altro
	for f in 3:
		var x := -3.4 if f % 2 == 0 else 3.4; var y := f * FL
		for s in [-0.24, 0.24]: tube("wood/l", [Vector3(x + s, y, -R + 1.75), Vector3(x + s, y + FL + 0.7, -R + 1.25)], 0.045, 4)
		for k in 11: tube("wood/l", [Vector3(x - 0.24, y + 0.25 + k * 0.31, -R + 1.71 - k * 0.045), Vector3(x + 0.24, y + 0.25 + k * 0.31, -R + 1.71 - k * 0.045)], 0.03, 4)
	# Condizionatori e cavi
	for k in 9:
		var B := Basis(Vector3.UP, (k % 4) * PI / 2); var y := 4.6 + k * 1.4
		box("slab/a", B * Vector3(-2.4 + (k % 3) * 2.4, y, -R + 0.35), Vector3(1.0, 0.62, 0.5), B); box("dark/a", B * Vector3(-2.6 + (k % 3) * 2.4, y, -R + 0.61), Vector3(0.44, 0.44, 0.02), B)
	for k in 12: cable("iron/c", Vector3(-R, 4.0 + k * 1.35, rng.randf_range(-4, 3)), Vector3(R, 4.6 + k * 1.3 + rng.randf_range(-1, 1.5), rng.randf_range(-4.5, 2)), rng.randf_range(0.4, 1.3), 0.022)
	# A terra: bancali, casse, il lampione, la porta da cui si è entrati
	for p in [[-2.9, -2.3, 0.1], [-2.8, -2.2, 0.1], [-1.5, -3.0, -0.2]]:
		for k in 2:
			var y := 0.09 + k * 0.2 + (0.4 if p == [-2.8, -2.2, 0.1] else 0.0)
			for q in 5: box("wood/b", Vector3(p[0], y, p[1] - 0.5 + q * 0.25), Vector3(1.4, 0.05, 0.19), Basis(Vector3.UP, p[2]))
			for q in 3: box("wood/b", Vector3(p[0] - 0.6 + q * 0.6, y - 0.07, p[1]), Vector3(0.12, 0.09, 1.1), Basis(Vector3.UP, p[2]))
	for k in 2:
		box("dark/s", Vector3(3.5, 0.5 + k * 0.85, -3.4), Vector3(0.95 - k * 0.25, 1.0 - k * 0.3, 0.8), Basis(Vector3.UP, -0.3)); 
		tube("iron/s", [Vector3(3.42, 0.5 + k * 0.85, -3.02), Vector3(3.40, 0.5 + k * 0.85, -2.96)], 0.28 - k * 0.09, 10)
	tube("iron/l", [Vector3(4.2, 0, -1.6), Vector3(4.2, 4.6, -1.6), Vector3(3.7, 5.0, -1.6), Vector3(2.9, 5.0, -1.6)], 0.07, 6); box("lit/l", Vector3(2.75, 4.92, -1.6), Vector3(0.62, 0.08, 0.26))
	omni(Vector3(2.7, 4.6, -1.5), Color("ffd98a"), 4.5, 7.5, true)
	for k in 60:
		box("glassw/p" if k % 3 else "slab/p", Vector3(rng.randf_range(-4, 4), 0.012, rng.randf_range(-4.4, 3)), Vector3(0.2, 0.01, 0.14), Basis(Vector3.UP, rng.randf_range(0, TAU)))
	finish(inner_mats())
	env(Color("86925c"), 0.62, Color("171c0e"), 0.008)
	# I riflettori verdi dal basso
	for p in [[-4.4, 7.4, -1.0], [4.4, 10.5, -3.4], [-4.0, 12.5, -4.4], [4.4, 5.2, 0.6]]: omni(Vector3(p[0], p[1], p[2]), Color("8ce02c"), 5.5, 7.0)
	omni(Vector3(0, 19, 0), Color("d8703c"), 4.0, 9.0)
	var s := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 200; sp.height = 400; s.mesh = sp; s.cast_shadow = 0
	s.material_override = mat("sky", {"low": Color("6e3a26"), "mid": Color("7c4630"), "high": Color("8c5236"), "cloud": Color("c98258"), "cover": 0.42}); world.add_child(s)
	aim(Vector3(0.7, 0.6, 5.3), Vector3(-0.1, 5.6, -4.2), 82, 3.5)
	var tones := [Color(0.34, 0.36, 0.28), Color(0.72, 0.70, 0.50), Color(1.2, 1.08, 0.76), Color(0.75, 1.0, 0.4), 1.2]
	tamer(Vector3(1.0, 0.02, 0.4), Vector2(-0.2, -1), tones, &"walk")
	var tint := Color(0.86, 0.84, 0.66)
	mob("furetto_mascherato_1", 0.85, Vector3(-0.35, 0.0, 0.5), tint, true)
	mob("lemure_1", 1.0, Vector3(-2.8, 0.72, -2.0), tint, true)
	mob("tasso_occhi_1", 0.95, Vector3(-3.3, 0.0, -0.6), tint, true)
	mob("tartaruga_cyborg_1", 0.9, Vector3(2.6, 0.0, -2.2), tint)
	mob("colibri_vortice_1", 0.7, Vector3(2.3, 2.6, -1.2), tint)
	await shot("cortile")
	quit()

func go() -> void:
	var args := OS.get_cmdline_user_args()
	OUT = args[1]
	root.size = SIZE; root.msaa_3d = Viewport.MSAA_4X
	root.positional_shadow_atlas_size = 4096
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	var f: Hd2dFilter = load("res://scenes/hd2d_filter.tscn").instantiate()
	f.config = f.config.duplicate(); f.config.sharp_half_height = 0.36; f.config.blur_pixels = 1.6
	root.add_child(f)
	call(args[0])
