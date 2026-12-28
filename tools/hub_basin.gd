extends SceneTree
## Il forno della conca dell'hub: terreno, rocce, cascata, erba e fili, in un modello solo coi suoi
## materiali dentro (art/hub/conca.res). Le forme di terreno, riva e roccia sono in HubGround.
## tools/godot.sh --headless --path . --script $PWD/tools/hub_basin.gd
var tools: Dictionary = {}
var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	bake.call_deferred()


func mat(kind: int, tint := Color.WHITE, glow := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/hub_paint.gdshader")
	m.set_shader_parameter("kind", kind); m.set_shader_parameter("tint", tint); m.set_shader_parameter("glow", glow)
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

func bake() -> void:
	rng.seed = 7
	# Terreno
	var step := 0.6
	for i in range(-34, 34):
		for j in range(-34, 40):
			var p := []
			for c in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var x: float = (i + c[0]) * step; var z: float = (j + c[1]) * step
				x += HubGround.noise().get_noise_2d(x * 40.0, z * 40.0) * 0.3; z += HubGround.noise().get_noise_2d(x * 40.0 + 90.0, z * 40.0) * 0.3
				p.append(Vector3(x, HubGround.height(x, z), z))
			var chunk := "ground"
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
			var big := HubGround.noise().get_noise_2d(cos(a) * 60.0 + k * 13.0, sin(a) * 60.0 + k * 31.0)
			var small := HubGround.noise().get_noise_2d(i * 37.0, k * 61.0)
			var r: float = HubGround.wall(a) + levels[k][0] + big * 1.7 + small * 0.8 + gap * (1.2 if k > 2 else 0.3)
			var y: float = levels[k][1] * lerpf(0.04, 1.0, open) * (1.0 + big * 0.35) - gap * (1.6 if k > 5 else 0.0)
			col.append(Vector3(cos(a) * r, y, sin(a) * r))
		grid.append(col)
	for i in cuts:
		# A sud è aperta: di lì passa il sentiero.
		if absf(wrapf(TAU * (i + 0.5) / cuts - PI / 2, -PI, PI)) < 0.42: continue
		for k in levels.size() - 1:
			var key := "rock"
			var A: Vector3 = grid[i][k]; var B: Vector3 = grid[i + 1][k]; var C: Vector3 = grid[i + 1][k + 1]; var D: Vector3 = grid[i][k + 1]
			tri(key, D, C, B); tri(key, D, B, A)
	for k in 46:
		var a := rng.randf_range(0, TAU)
		var near := k < 22
		var r := HubGround.shore(a) + rng.randf_range(-0.3, 0.7) if near else HubGround.wall(a) - rng.randf_range(0.2, 1.4)
		if absf(wrapf(a - PI / 2, -PI, PI)) < 0.66: continue
		var s := rng.randf_range(0.25, 0.75) if near else rng.randf_range(0.7, 1.7)
		var at := Vector3(cos(a) * r, 0, sin(a) * r); at.y = maxf(HubGround.height(at.x, at.z), -0.2)
		rock("rock", at, Vector3(s, s * rng.randf_range(0.8, 1.6), s), k)
	for k in 5: rock("rock", Vector3([-2.6, -1.5, 1.7, 2.7, 0.3][k], -0.2, [-12.4, -11.6, -11.8, -12.5, -13.4][k]), Vector3.ONE * [1.1, 0.7, 0.8, 1.2, 0.9][k], 90 + k)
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
		var a := rng.randf_range(0, TAU); var r := HubGround.shore(a) + pow(rng.randf(), 0.8) * 8.0 + 0.45
		var x := cos(a) * r; var z := sin(a) * r
		if k % 13 == 0: r = rng.randf_range(1.75, 2.3); x = cos(a) * r; z = sin(a) * r
		if r > HubGround.wall(a) - 0.5 and absf(wrapf(a - PI / 2, -PI, PI)) > 0.8: continue
		if absf(x - sin(z * 0.35) * 0.7) < 0.8 and z > 6.0: continue
		var at := Vector3(x, HubGround.height(x, z) - 0.03, z)
		if at.y < 0.05: continue
		var clump := HubGround.noise().get_noise_2d(x * 22.0, z * 22.0)
		var tall := rng.randf_range(0.16, 0.36) + maxf(clump, 0.0) * 0.55
		for b in 4:
			var w := rng.randf_range(0, TAU); var out := Vector3(cos(w), 0, sin(w)); var side := Vector3(-out.z, 0, out.x) * 0.035
			var base := at + out * 0.06; var tip := base + out * tall * 0.45 + Vector3.UP * tall
			var key := "grassb" if (k + b) % 3 == 0 else "grass"
			tri(key, base - side, tip, base + side); tri(key, base + side, tip, base - side)
		if clump > 0.05 and k % 4 == 0:
			var c := at + Vector3(0.05, tall * 1.05, 0.02); var s := 0.055
			s *= 1.5
			var up := Vector3(rng.randf_range(-0.5, 0.5), 1, rng.randf_range(-0.1, 0.7)).normalized(); var e := up.cross(Vector3.RIGHT).normalized(); var g := e.cross(up)
			for q in 5:
				var w0 := TAU * q / 5.0; var d0 := e * cos(w0) + g * sin(w0); var l := e * cos(w0 - 0.5) + g * sin(w0 - 0.5); var r0 := e * cos(w0 + 0.5) + g * sin(w0 + 0.5)
				for pair in [[l, r0], [r0, l]]:
					tri("flower", c, c + pair[0] * s * 0.7 + up * s * 0.25, c + pair[1] * s * 0.7 + up * s * 0.25); tri("flower", c + d0 * s * 1.3 + up * s * 0.45, c + pair[1] * s * 0.7 + up * s * 0.25, c + pair[0] * s * 0.7 + up * s * 0.25)
	# Le colline che chiudono la conca verso sud: girandosi non si vede mai la fine del mondo.
	var rings := [19.6, 21.5, 23.5, 26.0, 29.0, 33.0, 38.0, 44.0, 52.0]
	for i in 120:
		for k in rings.size() - 1:
			var p := []
			for c in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var a: float = TAU * ((i + c[0]) % 120) / 120.0
				var r: float = rings[k + c[1]] * (1.0 + 0.02 * sin(a * 37.0 + k + c[1]))
				p.append(Vector3(cos(a) * r, HubGround.height(cos(a) * r, sin(a) * r) - (0.12 if k + c[1] < 3 else 0.0), sin(a) * r))
			tri("ground", p[0], p[2], p[1]); tri("ground", p[0], p[3], p[2])
	# Canne e ninfee
	for k in 26:
		var a := rng.randf_range(0, TAU); var r := HubGround.shore(a) - rng.randf_range(0.7, 2.4)
		var c := Vector3(cos(a) * r, 0.012, sin(a) * r); var s := rng.randf_range(0.16, 0.34)
		if c.z < -7.0: continue
		for i in 7: tri("grassb", c, c + Vector3(cos(TAU * (i + 1) / 8.0), 0, sin(TAU * (i + 1) / 8.0)) * s, c + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * s)
		for i in 7: tri("grassb", c, c + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * s, c + Vector3(cos(TAU * (i + 1) / 8.0), 0, sin(TAU * (i + 1) / 8.0)) * s)
	# I fili, dalla cabina alle rocce.
	cable("iron", Vector3(-0.95, 4.95, 1.1), Vector3(-15.5, 9.5, -8.0), 1.7); cable("iron", Vector3(-1.05, 6.7, 0.8), Vector3(-16.0, 8.0, -4.0), 2.0)
	cable("iron", Vector3(1.28, 4.9, 0.3), Vector3(15.5, 11.5, -9.5), 2.4); cable("iron", Vector3(1.28, 4.8, 0.55), Vector3(16.5, 8.4, -3.0), 1.9)
	cable("iron", Vector3(-1.05, 7.0, 0.8), Vector3(-5.5, 12.6, -17.0), 1.3)
	var fall := ShaderMaterial.new(); fall.shader = load("res://shaders/hub_fall.gdshader")
	var mats := {"ground": mat(1), "rock": mat(0), "fall": fall, "grass": mat(12, Color("5f8a34")), "grassb": mat(12, Color("3f6d2c")), "flower": mat(8, Color("f3e3a0"), 0.25), "iron": mat(10)}
	var mesh := ArrayMesh.new()
	var count := 0
	for key: String in mats:
		var one: SurfaceTool = tools[key]
		one.index()
		one.commit(mesh, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		var k := mesh.get_surface_count() - 1
		mesh.surface_set_name(k, key); mesh.surface_set_material(k, mats[key])
		count += mesh.surface_get_array_index_len(k) / 3
	print("conca: %d triangoli, %s" % [count, error_string(ResourceSaver.save(mesh, "res://art/hub/conca.res", ResourceSaver.FLAG_COMPRESS))])
	quit()
