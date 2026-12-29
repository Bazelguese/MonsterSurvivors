extends "../../hub/sorgenti/hub.gd"
# Bozza usa e getta: dieci mappe di gioco, viste con la telecamera della partita (45 gradi) e più in basso, con squadra e orda.
# tools/godot.sh --fixed-fps 60 --path . --resolution 1920x1080 --script <questo file> -- <cartella>/ <nome,nome>
var HERE := (get_script() as Script).resource_path.get_base_dir() + "/"
var nz := FastNoiseLite.new()
var foes: Array[Texture2D] = []
var cards: Array[Node3D] = []
var plants := {}
var land := {}
const H := Vector2(1.5, -3.0) # dove sta il domatore: lì attorno la terra è in piano
var far_tone := "808080"
var up := func(_x: float, _z: float) -> float: return 0.0

func own_mat(n: String, p: Dictionary) -> ShaderMaterial:
	var s := Shader.new(); s.code = FileAccess.get_file_as_string(HERE + n + ".gdshader")
	var m := ShaderMaterial.new(); m.shader = s
	for k in p:
		m.set_shader_parameter(k, Color(p[k]) if p[k] is String else p[k])
	return m
func rocky(top: Array, side: Array, more := {}) -> ShaderMaterial:
	var p := {"top1": top[0], "top2": top[1], "top3": top[2], "side1": side[0], "side2": side[1], "side3": side[2], "grain": 9.0}
	p.merge(more, true); return own_mat("land", p)
func paint(k: int, c := "ffffff", g := 0.0) -> ShaderMaterial: return mat("paint", {"kind": k, "tint": Color(c), "glow": g})
func n2(x: float, z: float, f := 1.0) -> float: return nz.get_noise_2d(x * f, z * f)
func y(x: float, z: float) -> float: return maxf(up.call(x, z), land.get("sea", -99.0))
func on(x: float, z: float, plus := 0.0) -> Vector3: return Vector3(x, y(x, z) + plus, z)

# La terra: una griglia sola coi pendii dolci.
func terra(p: Dictionary, high: Callable, half := 80.0, step := 0.5) -> void:
	land = p; var here: float = high.call(H.x, H.y); up = func(x: float, z: float) -> float: return lerpf(here, high.call(x, z), smoothstep(2.6, 5.5, Vector2(x, z).distance_to(H)))
	var n := int(half * 2 / step); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n + 1:
		for i in n + 1:
			var x := i * step - half; var z := j * step - half - 30.0; var e := 0.4
			st.set_normal(Vector3(y(x - e, z) - y(x + e, z), 2 * e, y(x, z - e) - y(x, z + e)).normalized()); st.set_uv(Vector2(up.call(x, z), 0)); st.add_vertex(on(x, z))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			st.add_index(a)
			st.add_index(a + 1)
			st.add_index(a + n + 2)
			st.add_index(a)
			st.add_index(a + n + 2)
			st.add_index(a + n + 1)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = own_mat("suolo", p); m.cast_shadow = 0; world.add_child(m)
func road_gap(x: float, z: float) -> float: # quanto manca al sentiero più vicino
	var r := 9.0
	for q: Vector4 in land.roads:
		var a := Vector2(q.x, q.y); var b := Vector2(q.z, q.w) - a
		if b.length() > 0.1:
			r = minf(r, (Vector2(x, z) - a - b * clampf((Vector2(x, z) - a).dot(b) / b.length_squared(), 0, 1)).length())
	return r
func roads(list: Array) -> PackedVector4Array:
	var r := PackedVector4Array()
	for q in list:
		r.append(Vector4(q[0], q[1], q[2], q[3]))
	while r.size() < 6: r.append(Vector4())
	return r
# Una pianta del foglio della brughiera, ritta.
func plant(set_name: String, kind: int, at: Vector3, size: float) -> void:
	if not plants.has(set_name):
		var t := SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		plants[set_name] = t
	var s: SurfaceTool = plants[set_name]
	var w := size * 0.5 * (1 if rng.randf() < 0.5 else -1)
	var tint := rng.randf()
	var lean := Vector3(0, 0.86, -0.5)
	for q in [[-w, 0, 0, 1], [w, 1, 1, 0], [w, 0, 1, 1], [-w, 0, 0, 1], [-w, 1, 0, 0], [w, 1, 1, 0]]:
		s.set_uv(Vector2(q[2], q[3])); s.set_uv2(Vector2(kind, tint)); s.add_vertex(at + Vector3(q[0], -0.03, 0) + lean * q[1] * size)
func sow(set_name: String, kinds: Array, count: int, size: Vector2, skip: Callable, thick := 0.0, area := Rect2(-34, -52, 68, 66)) -> void:
	for k in count:
		var x := rng.randf_range(area.position.x, area.end.x); var z := rng.randf_range(area.position.y, area.end.y)
		if n2(x, z, 4.0) < thick or up.call(x, z) < land.get("sea", -99.0) + 0.12 or skip.call(x, z):
			continue
		plant(set_name, kinds[rng.randi() % kinds.size()], on(x, z), rng.randf_range(size.x, size.y))
func sprouts(set_name: String, a: String, b: String, c := "d8c070", own := 0.0) -> void:
	if not plants.has(set_name): return # lì non ne è cresciuta nessuna
	var m := MeshInstance3D.new(); m.mesh = (plants[set_name] as SurfaceTool).commit(); m.cast_shadow = 0
	m.material_override = own_mat("pianta", {"sheet": load("res://art/moor/plants.png"), "leaf_low": a, "leaf_high": b, "bud": c, "own": own}); world.add_child(m); plants.erase(set_name)

func rock(key: String, at: Vector3, size: Vector3, seed: int) -> void: # ogni faccia guarda in fuori
	var r := RandomNumberGenerator.new(); r.seed = seed; var rings := []
	for j in 5:
		var ring := []; var t := j / 4.0
		for i in 7:
			var a := TAU * (i + r.randf_range(-0.2, 0.2)) / 7.0 + j * 0.3; var w := (1.0 - pow(t, 2.4) * 0.72) * r.randf_range(0.8, 1.1)
			ring.append(at + Vector3(cos(a) * w * size.x, (t - 0.12) * size.y * r.randf_range(0.93, 1.05), sin(a) * w * size.z))
		rings.append(ring)
	shell(key, rings, at + Vector3.UP * size.y * 0.4, at + Vector3.UP * size.y * 0.95)
func shell(key: String, rings: Array, heart: Vector3, top: Vector3) -> void:
	var out := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		if (c - a).cross(b - a).dot((a + b + c) / 3.0 - heart) > 0.0:
			tri(key, a, b, c)
		else:
			tri(key, a, c, b)
	var n: int = rings[0].size()
	for i in n:
		var j := (i + 1) % n
		for k in rings.size() - 1:
			out.call(rings[k][i], rings[k][j], rings[k + 1][j])
			out.call(rings[k][i], rings[k + 1][j], rings[k + 1][i])
		out.call(rings[-1][i], rings[-1][j], top)
func pipe(key: String, pts: Array, radii: Array, n := 8, rough := 0.12) -> void:
	var rings := []
	for k in pts.size():
		var w: Vector3 = ((pts[mini(k + 1, pts.size() - 1)] as Vector3) - pts[maxi(k - 1, 0)]).normalized()
		var a := w.cross(Vector3.BACK if absf(w.z) < 0.9 else Vector3.UP).normalized()
		var b := a.cross(w)
		var ring := []
		for i in n:
			ring.append((pts[k] as Vector3) + (a * cos(TAU * i / n) + b * sin(TAU * i / n)) * float(radii[k]) * (1.0 + rough * sin(i * 2.3 + k)))
		rings.append(ring)
	for k in pts.size() - 1:
		for i in n:
			var j := (i + 1) % n
			quad(key, rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i])
			quad(key, rings[k][j], rings[k][i], rings[k + 1][i], rings[k + 1][j])
	var cap := func(ring: Array, c: Vector3) -> void:
		for i in n:
			tri(key, ring[i], ring[(i + 1) % n], c)
			tri(key, ring[(i + 1) % n], ring[i], c)
	cap.call(rings[-1], pts[-1]); cap.call(rings[0], pts[0])
func column(key: String, at: Vector3, r: float, tall: float, turn := 0.0) -> void: # un prisma a sei lati
	var rings := []
	for q in [-0.6, tall]:
		var ring := []
		for i in 6:
			ring.append(at + Vector3(cos(turn + TAU * i / 6) * r, q, sin(turn + TAU * i / 6) * r))
		rings.append(ring)
	shell(key, rings, at + Vector3.UP * tall * 0.4, at + Vector3.UP * tall)
func shard(key: String, at: Vector3, to: Vector3, r: float) -> void: # una scheggia a punta
	pipe(key, [at, at.lerp(to, 0.45), to], [r, r * 0.72, 0.02], 5)
func stump(at: Vector3, r: float, tall: float, k := 0) -> void: # un tronco gigante spezzato, con le radici
	var bark := []; var n := 13
	for q in [[-0.4, 1.5], [0.35, 1.18], [1.2, 1.0], [tall, 0.94]]:
		var ring := []
		for i in n:
			var a := TAU * i / n
			var w: float = r * q[1] * (1 + 0.07 * sin(i * 2.7 + k))
			ring.append(at + Vector3(cos(a) * w, q[0] + (0.55 * absf(sin(i * 1.9 + k)) if q[0] == tall else 0.0), sin(a) * w))
		bark.append(ring)
	var top := at + Vector3.UP * (tall - 0.1)
	for i in n:
		var j := (i + 1) % n
		for m in 3:
			quad("bark", bark[m + 1][i], bark[m + 1][j], bark[m][j], bark[m][i])
			quad("bark", bark[m + 1][j], bark[m + 1][i], bark[m][i], bark[m][j])
		tri("wood" if i % 2 else "wood2", top, bark[3][i] * Vector3(1, 0, 1) + Vector3.UP * top.y, bark[3][j] * Vector3(1, 0, 1) + Vector3.UP * top.y)
	for q in 7:
		var a := TAU * q / 7 + k; var w := Vector3(cos(a), 0, sin(a)); var far := at + w * r * (2.0 + 0.5 * sin(q * 2.0 + k)); far.y = y(far.x, far.z) - 0.05
		pipe("bark", [at + w * r * 0.75 + Vector3.UP * 0.8, at + w * r * 1.35 + Vector3.UP * 0.4, far], [r * 0.30, r * 0.22, 0.05], 6)
func flags(center: Vector2, r: float, count := 9) -> void:
	for k in count:
		var a := TAU * k / count + 0.35; var x := center.x + cos(a) * r; var z := center.y + sin(a) * r
		if up.call(x, z) > land.get("sea", -99.0) and Vector2(x, z).distance_to(H) > 5.4:
			plant("flags", 6, on(x, z), 2.6)


# L'orda: gli sprite veri passati nei tre viola del gioco, con gli occhi rossi.
func paint_foes() -> void:
	var map: Resource = load("res://data/config/eyes.tres")
	for e: Resource in map.sprites:
		var path: String = e.sprite.resource_path
		if path.contains("_3") or not (path.contains("furetto") or path.contains("medusa") or path.contains("talpa") or path.contains("lumaca") or path.contains("tasso") or path.contains("tartaruga") or path.contains("lemure") or path.contains("colibri")):
			continue
		var img: Image = (e.sprite as Texture2D).get_image(); img.clear_mipmaps(); img.convert(Image.FORMAT_RGBA8); img.resize(128, 128, Image.INTERPOLATE_BILINEAR); var out := img.duplicate() as Image
		for py in 128:
			for px in 128:
				var c := img.get_pixel(px, py)
				if c.a < 0.5:
					out.set_pixel(px, py, Color(0, 0, 0, 0))
					continue
				var l := c.get_luminance(); var t := Color("2a1840") if l < 0.16 else (Color("5b3a8c") if l < 0.62 else Color("7a57b0"))
				if img.get_pixel(maxi(px - 3, 0), maxi(py - 3, 0)).a < 0.5:
					t = Color("a58ad6")
				for q: Vector3 in e.eyes:
					var d := Vector2(px / 128.0 - q.x, py / 128.0 - q.y).length() / maxf(q.z, 0.03)
					if d < 1.35:
						t = Color("ffb090") if d < 0.45 else Color("ff1e18")
				out.set_pixel(px, py, t)
		out.generate_mipmaps(); foes.append(ImageTexture.create_from_image(out))
func card(tex: Texture2D, tall: float, at: Vector3, flip := false, tint := Color.WHITE) -> void:
	var img := tex.get_image(); var used := img.get_used_rect(); var s := Sprite3D.new(); s.texture = tex; s.pixel_size = tall / used.size.y; s.centered = false; s.flip_h = flip
	s.offset = Vector2(-used.get_center().x if not flip else -(img.get_width() - used.get_center().x), -(img.get_height() - used.end.y)); s.modulate = tint
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD; s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; s.shaded = false; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	s.position = at; world.add_child(s); cards.append(s)
func horde(count: int, skip: Callable, near := 3.6, far := 25.0, center := H + Vector2(0, -3)) -> void:
	var got: Array[Vector2] = []; var tries := 0
	while got.size() < count and tries < 9000:
		tries += 1; var a := rng.randf() * TAU; var r := near + (far - near) * pow(rng.randf(), 0.75); var p := center + Vector2(cos(a) * r * 1.35, sin(a) * r)
		if p.y > 8 or skip.call(p.x, p.y) or got.any(func(o: Vector2) -> bool: return o.distance_to(p) < 1.15) or p.distance_to(H) < 2.6:
			continue
		got.append(p); card(foes[rng.randi() % foes.size()], rng.randf_range(1.0, 1.45), on(p.x, p.y), rng.randf() < 0.5)
func squad(names: Array, places: Array) -> void:
	for k in names.size():
		var p := on(places[k][0] + H.x, places[k][1] + H.y - 2.0); puff(p + Vector3.UP * 0.07, Vector2(2.3, 2.3), Color(1, 1, 1, 0.30), 0, Basis(Vector3.RIGHT, -PI / 2)); card(load("res://art/sprites/%s.png" % names[k]), 1.25, p, k % 2 == 1)
func light(from: Vector3, c: String, e: float, ambient: String, power: float, fog: String, thick: float) -> void:
	var l := DirectionalLight3D.new(); l.shadow_enabled = true; l.directional_shadow_max_distance = 90; l.shadow_bias = 0.05
	l.look_at_from_position(from, Vector3.ZERO); l.light_color = Color(c); l.light_energy = e; world.add_child(l); var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(1400, 1400); w.mesh = pm; w.position.y = maxf(land.get("sea", -2.6), -9.0) - 0.15; w.cast_shadow = 0; w.material_override = paint(8, far_tone); world.add_child(w); env(Color(ambient), power, Color(fog), thick)
func sky(a: String, b: String, c: String, d: String) -> void:
	var s := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 300; sp.height = 600; s.mesh = sp; s.cast_shadow = 0
	s.material_override = mat("sky", {"low": Color(a), "mid": Color(b), "high": Color(c), "cloud": Color(d), "cover": 0.5}); world.add_child(s)
func done(m: Dictionary) -> void:
	m.merge({"dark": paint(8, "0a0a0b"), "wood": paint(12, "8a6a42"), "wood2": paint(12, "745634"), "plank": paint(6), "iron": paint(10), "straw": paint(12, "b08a3a"), "bone": paint(12, "b4ab94"), "cloth": paint(12, "5c1f2c"), "bark": rocky(["4c5a30", "3c4a28", "5c6636"], ["33291f", "45372a", "5a4836"], {"edge": 0.85})}); finish(m)
	if plants.has("flags"):
		sprouts("flags", "3a2c2c", "6a5450", "9c1c34")

# --- Le mappe --------------------------------------------------------------------------------
const NOPE := [0.0, 0.0, 0.0, 0.0]
func lago() -> void:
	terra({"soil": "3a4236", "low": "465a42", "high": "667450", "path": "6e6a54", "stone": "5a5a50", "sea": 0.0, "deep": "0b333f", "shallow": "1f6470", "foam": "6fae9f", "pattern": 0, "roads": roads([[-30, 4, -2, 0], [-2, 0, 4, -14], [4, -14, 22, -22]])},
		func(x: float, z: float) -> float: var d := absf(x * 0.35 - z - 2 + n2(x, 0, 3) * 7); return 0.55 - maxf(minf(d - 3.2, Vector2(x - 9, z + 14).length() - 3.0), -2) * 0.17 + n2(x, z, 6) * 0.8 - 0.25 * smoothstep(30, 60, -z))
	var wet := func(x: float, z: float) -> bool: return up.call(x, z) < -0.75
	sow("reed", [0, 1], 2600, Vector2(1.2, 2.2), func(x, z): return up.call(x, z) > 0.42, -0.15); sow("reed", [5], 420, Vector2(1.4, 2.2), func(x, z): return up.call(x, z) > 0.5); sprouts("reed", "4f5c30", "93984e", "c89a4a")
	for h in [[7.5, -12.5, 0.3], [12.5, -13.5, -0.4], [9.5, -18, 0.1], [-10, -15, 0.5]]:
		hut(Vector3(h[0], 1.1, h[1]), h[2])
	for q in [[3.5, -8.5, 6.8, -11.2], [8.8, -12.4, 11.2, -13.2], [8.2, -13.8, 9.2, -16.8]]:
		pier(Vector3(q[0], 0.75, q[1]), Vector3(q[2], 1.0, q[3]))
	for t in [[-11, -7, 1.7], [-22, -12, 2.2], [24, 0, 2.0], [22, -36, 2.4], [-14, -34, 2.6], [2, -42, 2.4]]:
		tree("willow", on(t[0], t[1], -0.15), t[2], t[0], Color(0.62, 0.66, 0.42))
	for k in 26:
		var x := rng.randf_range(-26, 26)
		var z := rng.randf_range(-40, 9)
		rock("rock", on(x, z, -0.1), Vector3(1, 0.8, 0.9) * rng.randf_range(0.3, 1.0), k)
	flags(Vector2(8, -13), 10); done({"rock": rocky(["56603c", "666c44", "7a7a50"], ["3c4240", "50564f", "666a5e"])})
	horde(165, wet); squad(["medusa_ciclope_1", "axolotl_1", "lumaca_felce_1"], [[-3.6, -1.6], [3.4, 0.6], [-1.8, 4.6]])
	light(Vector3(-9, 9, -4), "f4dcb0", 0.72, "6c8c98", 0.70, "86887a", 0.004); sky("d89a62", "96705e", "3c5c68", "e8b880")
func hut(at: Vector3, turn: float) -> void:
	var b := Basis(Vector3.UP, turn)
	for x in [-1.3, 1.3]:
		for z in [-1.1, 1.1]:
			tube("plank", [at + b * Vector3(x, -2.2, z), at + b * Vector3(x, 1.5, z)], 0.10, 6)
	box("plank", at, Vector3(3.3, 0.14, 2.9), b); box("plank", at + b * Vector3(0, 0.8, -0.2), Vector3(2.3, 1.5, 1.9), b); box("dark", at + b * Vector3(0, 0.6, 0.76), Vector3(0.7, 1.1, 0.04), b)
	for s in [-1, 1]:
		box("straw", at + b * Vector3(s * 0.85, 1.95, -0.2), Vector3(2.0, 0.2, 2.7), b * Basis(Vector3.BACK, -s * 0.62))
func pier(a: Vector3, b: Vector3) -> void:
	var d := b - a; var n := int(d.length() / 0.42); var w := Basis(Vector3.UP, atan2(d.x, d.z))
	for k in n:
		box("plank", a.lerp(b, (k + 0.5) / n) + Vector3.UP * 0.03 * sin(k * 2.7), Vector3(1.4, 0.09, 0.34), w * Basis(Vector3.UP, 0.05 * sin(k * 4.0)))
	for k in range(0, n, 4):
		for s in [-0.65, 0.65]:
			var p := a.lerp(b, k / float(n)) + w * Vector3(s, 0, 0)
			tube("plank", [p + Vector3.DOWN * 2, p + Vector3.UP * 0.4], 0.07, 5)

func palude() -> void:
	terra({"soil": "33291c", "low": "423822", "high": "565630", "path": "5c4c34", "stone": "38352a", "sea": 0.0, "deep": "0c1618", "shallow": "18282a", "foam": "48583a", "pattern": 0, "roads": roads([[-30, 8, -3, 1], [-3, 1, 9, -10], [9, -10, 2, -26], [9, -10, 30, -8]])},
		func(x: float, z: float) -> float: return minf(0.6 - road_gap(x, z) * 0.13, 0.42) + n2(x, z, 7) * 0.75)
	var o := on(8.5, -11, -0.2); stump(o, 2.9, 3.4, 2); box("dark", o + Vector3(-0.6, 1.2, 2.9), Vector3(1.5, 2.2, 0.3)); puff(o + Vector3(-0.6, 1.2, 3.3), Vector2(3, 3), Color(0.7, 0.9, 0.3, 0.25))
	for k in 17: # le mangrovie, basse e senza chioma: archi di radici
		var x: float = [-8, -14, 17, 20, -20, -5, 1, 14, -11, 25, -26, -17, 6, 22, -30, 12, -7][k]; var z: float = [-12, -14, -4, -18, 0, -19, -34, -27, -29, -30, -24, 9, 8, 7, -10, 9, 10][k]; mangrove(Vector3(x, -0.2, z), 0.32 + 0.12 * (k % 3), k)
	sow("reed", [0, 1, 4], 2400, Vector2(0.9, 1.7), func(_x, _z): return false, -0.05); sow("reed", [5], 420, Vector2(1.2, 2.2), func(_x, _z): return false); sprouts("reed", "3a4a22", "74803a", "a8b04a", 0.12)
	sow("dead", [7], 60, Vector2(2.4, 4.6), func(x, z): return absf(x) < 4 and z > -6); sprouts("dead", "3a3226", "6a5c44")
	for k in 9:
		lily(rng.randf_range(-16, 16), rng.randf_range(-22, 8))
	flags(Vector2(8.5, -11), 11); done({"lily": paint(12, "5c7a34")})
	for k in 12:
		puff(Vector3(rng.randf_range(-24, 24), 0.7, rng.randf_range(-34, 4)), Vector2(12, 3), Color(0.55, 0.62, 0.32, 0.13))
	horde(165, func(x, z): return up.call(x, z) < -0.45 or Vector2(x - 8.5, z + 11).length() < 5.0); squad(["lombrico_1", "medusa_ciclope_1", "lumaca_felce_1"], [[-3.4, 0.2], [2.6, -1.4], [3.0, 4.2]])
	light(Vector3(-6, 10, -3), "dcdcb4", 0.62, "7c8878", 0.68, "4c5a40", 0.010); sky("8a9456", "66744a", "3a4a34", "a4ac70")
func mangrove(o: Vector3, r: float, k: int) -> void:
	var s := sin(k * 1.9); var top := o + Vector3(s * 0.6, 3.8 + r * 3, 0.2)
	pipe("bark", [o + Vector3.UP * 1.5, o + Vector3(s * 0.3, 2.6, 0), top], [r * 1.2, r, r * 0.6], 7)
	for q in 8:
		var a := q * TAU / 8 + k
		var w := Vector3(cos(a), 0, sin(a))
		pipe("bark", [o + Vector3.UP * 1.9, o + w * 0.9 + Vector3.UP * 1.5, o + w * 1.7 + Vector3.UP * 0.6, o + w * 2.1 + Vector3.UP * -0.6], [r * 0.6, 0.17, 0.13, 0.08], 5)
	for q in 5:
		var a := q * 1.3 + k
		var w := Vector3(cos(a), 0.6, sin(a))
		pipe("bark", [top, top + w * 1.1, top + w * 1.8 + Vector3.UP * 0.7], [r * 0.4, 0.09, 0.02], 5)
func lily(x: float, z: float) -> void:
	for k in 7:
		var p := Vector3(x + rng.randf_range(-1.8, 1.8), 0.03, z + rng.randf_range(-1.8, 1.8))
		if up.call(p.x, p.z) < -0.2:
			column("lily", p + Vector3.DOWN * 0.02, rng.randf_range(0.2, 0.45), 0.03, k)

func foresta() -> void:
	terra({"soil": "28301f", "low": "2f4026", "high": "44582f", "path": "4a3d28", "stone": "3a382c", "pattern": 6, "mark": "8a9a42", "roads": roads([[-30, 2, -4, 1], [-4, 1, 6, -8], [6, -8, 5, -40], [6, -8, 32, -4]])},
		func(x: float, z: float) -> float: return n2(x, z, 5) * 1.0)
	stump(on(8.5, -13, -0.1), 3.6, 2.6, 1); stump(on(-14, -12, -0.1), 2.6, 3.6, 4); stump(on(20, 2, -0.1), 2.3, 2.0, 6); stump(on(-20, 6, -0.1), 2.7, 3.0, 8)
	var a := on(-17, -2.5, 1.0); var b := on(-2.8, -11.5, 1.2) # il tronco caduto
	pipe("bark", [a, a.lerp(b, 0.3), a.lerp(b, 0.7), b], [1.65, 1.5, 1.4, 1.25], 11)
	for k in 6:
		var p := a.lerp(b, 0.12 + k * 0.15) + Vector3(0.2, 1.2, 0.3)
		shard("bark", p, p + Vector3(0.6 * sin(k * 3.0), 1.3, 0.5), 0.2)
	for t in [[-9, -33, 2.4], [3, -44, 3.0], [16, -36, 2.6], [27, -26, 2.8], [-24, -30, 3.0], [-32, -16, 2.6], [33, -12, 2.6], [-14, -48, 3.2], [24, -50, 3.2]]: # quelli ancora in piedi, sul fondo
		var o := on(t[0], t[1]); pipe("bark", [o, o + Vector3.UP * 1.5, o + Vector3.UP * 5, o + Vector3.UP * 40], [t[2] * 1.7, t[2] * 1.1, t[2], t[2] * 0.7], 11)
	sow("fern", [0, 1, 4], 4200, Vector2(0.9, 1.9), func(x, z): return Vector2(x - 8.5, z + 13).length() < 4.6, -0.12); sprouts("fern", "2c4a2a", "5c7f3c")
	sow("cap", [5], 330, Vector2(1.0, 1.7), func(_x, _z): return false); sprouts("cap", "5a4a34", "a08a62", "d0642c")
	for k in 40:
		var x := rng.randf_range(-28, 28)
		var z := rng.randf_range(-42, 9)
		if absf(x) > 3 or z < -5:
			rock("rock", on(x, z, -0.1), Vector3(1.1, 0.8, 1) * rng.randf_range(0.3, 1.1), k)
	flags(Vector2(8, -13), 12); done({"rock": rocky(["3c5626", "4c682e", "5c7a36"], ["333630", "464a40", "5c5e50"])})
	for k in 5:
		puff(Vector3(-12 + k * 6.5, 8, -16 - k % 3 * 5), Vector2(3.0, 24), Color(0.85, 0.95, 0.5, 0.10), 1, Basis(Vector3.BACK, -0.4))
	horde(165, func(x, z): return Vector2(x - 8.5, z + 13).length() < 5.2 or Vector2(x + 14, z + 12).length() < 4.2 or absf((x + 17) * 0.63 + (z + 2.5)) < 2.6 and x < -1.5 and x > -18); squad(["scoiattolo_1", "cervo_1", "lumaca_felce_1"], [[-3.4, 0.4], [3.4, -1.2], [2.2, 4.6]])
	light(Vector3(-7, 11, 3), "f0ecc0", 0.72, "68807a", 0.62, "354a38", 0.011); sky("8aa058", "56743e", "33502e", "a8b870")

func vulcano() -> void:
	var river := func(x: float, z: float) -> float: return minf(absf(x + 9 - sin(z * 0.16) * 5 + z * 0.25), absf(z + 16 + sin(x * 0.2) * 3 - x * 0.12) + 1.2 * smoothstep(3, -3, x + 1))
	terra({"soil": "231f20", "low": "302a2a", "high": "443936", "path": "4c4442", "stone": "2c2526", "sea": -0.35, "wet": 1, "deep": "4a120a", "shallow": "b8300a", "foam": "ee6a16", "pattern": 2, "mark": "120d0e", "roads": roads([[30, 6, 2, 1], [2, 1, 8, -10], [8, -10, 9, -40]])},
		func(x: float, z: float) -> float: var bridge := maxf(0.0, 2.6 - absf(x - 6.5)) * 0.9 + maxf(0.0, 2.6 - absf(z - 3)) * 0.9 * smoothstep(0, -4, x); return clampf((river.call(x, z) - 2.0) * 0.45, -1.0, 0.35) + bridge * 0.4 * smoothstep(4.0, 0.0, river.call(x, z)) + n2(x, z, 6) * 0.45 * smoothstep(1.5, 4.0, river.call(x, z)))
	for g in [[12, -9.5, 19], [-4.5, -9, 13], [22, -24, 20], [-20, -8, 16], [-6, -28, 18], [17, 3, 9], [-22, -30, 18]]: # le canne di basalto
		for k in g[2]:
			var a: float = k * 2.4
			var r := sqrt(k) * 0.82
			var h := 2.9 - r * 0.42 + 0.7 * sin(k * 3.7)
			column("basalt", on(g[0] + cos(a) * r, g[1] + sin(a) * r * 0.9), 0.52, maxf(h, 0.4), 0.3)
	for k in 34:
		var x := rng.randf_range(-26, 26)
		var z := rng.randf_range(-40, 9)
		if river.call(x, z) > 3 and (absf(x) > 3 or z < -4):
			rock("rock", on(x, z, -0.1), Vector3(1, 0.9, 0.9) * rng.randf_range(0.25, 0.95), k)
	for i in 30: # il cono, lontano
		var g := func(a: float, t: float) -> Vector3: var r := lerpf(46, 6, pow(t, 0.7)) * (1 + 0.09 * sin(a * 7.0 + t * 3) * (1 - t * 0.6)); return Vector3(16 + cos(a) * r, t * 34, -84 + sin(a) * r)
		for k in 6:
			var a := TAU * i / 30
			var b := TAU * (i + 1) / 30
			quad("cone", g.call(b, (k + 1) / 6.0), g.call(a, (k + 1) / 6.0), g.call(a, k / 6.0), g.call(b, k / 6.0))
			quad("cone", g.call(a, (k + 1) / 6.0), g.call(b, (k + 1) / 6.0), g.call(b, k / 6.0), g.call(a, k / 6.0))
	for q in [0.0, 0.8]:
		var p := []
		var rr := []
		for k in 22:
			var t := k / 21.0
			var a: float = PI / 2 + q - 0.2 + 0.11 * sin(t * 9.0 + q)
			var r := lerpf(46, 6, pow(1 - t, 0.7)) * 1.03
			p.append(Vector3(16 + cos(a) * r, (1 - t) * 34, -84 + sin(a) * r))
			rr.append(0.7 + 0.5 * absf(sin(k * 1.7)))
		pipe("hot", p, rr, 5)
	sow("dead", [7], 34, Vector2(2.0, 3.8), func(x, z): return absf(x) < 5 and z > -6 or river.call(x, z) < 3); sprouts("dead", "1c1718", "40353a"); sow("ash", [4, 1], 420, Vector2(0.6, 1.1), func(x, z): return river.call(x, z) < 2.6, 0.02); sprouts("ash", "4a2e22", "8a4a2a")
	for z in [6, -2, -10, -20, -30]:
		omni(Vector3(-9 + sin(z * 0.16) * 5 - z * 0.25, 1.0, z), Color("ff5a18"), 2.4, 8.0)
	for x in [2, 12, 22]:
		omni(Vector3(x, 1.0, -16 - sin(x * 0.2) * 3 + x * 0.12), Color("ff5a18"), 2.2, 8.0)
	flags(Vector2(8, -8), 11); done({"basalt": rocky(["4a4244", "584e4e", "686060"], ["211d20", "2f2a2d", "403a3d"], {"edge": 0.6}), "rock": rocky(["3c3432", "4a403c", "5a4c46"], ["221c1c", "312828", "44383a"]), "cone": rocky(["352a2a", "44342f", "523e36"], ["2a2022", "3a2b2a", "4c382f"]), "hot": paint(8, "e8480e", 0.6)})
	for k in 40:
		puff(Vector3(rng.randf_range(-16, 16), rng.randf_range(0.3, 6), rng.randf_range(-20, 6)), Vector2(0.10, 0.10), Color(1.0, 0.5, 0.15, 0.9))
	horde(165, func(x, z): return river.call(x, z) < 2.4 and absf(x - 6.5) > 2.2 or Vector2(x - 12, z + 9.5).length() < 4.4 or Vector2(x + 4.5, z + 9).length() < 3.8); squad(["furetto_mascherato_1", "clamidosauro_1", "talpa_geode_1"], [[-2.8, 0.6], [3.4, -1.0], [2.6, 4.6]])
	light(Vector3(6, 10, 5), "ffd8c0", 0.62, "7e7076", 0.62, "4a2a24", 0.006); sky("a8482a", "4c302e", "241f26", "5c3a36")

func altopiano() -> void:
	var edge := func(x: float, z: float) -> float: var a := 21.0 + n2(x, z, 2.5) * 11 - Vector2(x * 0.8 + 1, z + 5).length(); var b := 13.0 + n2(x, z, 3) * 7 - Vector2(x - 34, z + 26).length(); var c := 15.0 + n2(x, z, 3) * 7 - Vector2(x + 34, (z + 34)).length(); var d := 16.0 + n2(x, z, 3) * 7 - Vector2(x - 2, (z + 58) * 0.8).length(); var bridge := 2.4 - absf(z + 13 + (x - 16) * 0.75) if x > 10 and x < 32 else -9.0; return maxf(maxf(maxf(a, b), maxf(c, d)), bridge)
	terra({"soil": "4e4e34", "low": "63663a", "high": "86844a", "path": "857252", "stone": "7a6448", "sea": -9.0, "wet": 2, "deep": "8a9ca0", "shallow": "a8b6b4", "foam": "c6cdc6", "pattern": 0, "roads": roads([[-20, -3, -2, 1], [-2, 1, 12, -10], [12, -10, 34, -27]])},
		func(x: float, z: float) -> float: return clampf(edge.call(x, z) * 5.0, -11.0, 0.0) + n2(x, z, 6) * 0.6)
	arch(on(-6, -12.5), 0.3, 0.95); arch(on(2, -56), -0.2, 2.2)
	for q in [[8.0, -12.0, 1.0], [11.5, -14.5, 0.8], [13, -5, 0.75], [-14, 2, 0.8], [36, -28, 1.6], [-32, -32, 1.8], [2, -18.5, 0.9]]: # le pietre in equilibrio
		var o := on(q[0], q[1]); var s: float = q[2]; var h := 0.0
		for k in 4:
			var w: float = s * [1.0, 1.35, 0.7, 1.0][k]
			rock("rock", o + Vector3(0.12 * sin(k * 2.0), h, 0), Vector3(w, s * 1.05, w * 0.85), k * 5 + int(q[0]))
			h += s * 0.86
	var p0 := on(-4.6, -12.2) + Vector3(0, 3.9, 0); var p1 := on(8.0, -12.0) + Vector3(0, 3.7, 0); cable("iron", p0, p1, 0.9, 0.03) # la corda di stendardi
	for k in 15:
		var t := (k + 0.5) / 15
		var c := p0.lerp(p1, t) + Vector3.DOWN * 3.6 * t * (1 - t)
		for s in 3:
			quad(["cloth", "straw", "bone"][k % 3], c + Vector3(-0.22 + s * 0.16, -s * 0.18, 0.02), c + Vector3(0.22 + s * 0.16, -s * 0.18, 0.02), c + Vector3(0.38 + s * 0.16, -0.20 - s * 0.18, 0.02), c + Vector3(-0.06 + s * 0.16, -0.20 - s * 0.18, 0.02))
	sow("gr", [0, 1, 4], 5200, Vector2(0.7, 1.4), func(x, z): return edge.call(x, z) < 0.6, -0.12); sow("gr", [2, 3], 380, Vector2(0.9, 1.4), func(x, z): return edge.call(x, z) < 0.6); sprouts("gr", "66683a", "a8a25c", "c8c4b0")
	tree("umbrella", on(35, -22), 2.6, 1.0, Color(0.75, 0.72, 0.5)); tree("gnarled", on(-31, -28), 2.6, 2.0, Color(0.75, 0.72, 0.5)); tree("gnarled", on(-17, -9), 1.5, 0.5, Color(0.75, 0.72, 0.5))
	flags(Vector2(0, -12), 9.5); done({"rock": rocky(["8a8250", "9c9460", "aaa274"], ["5c4e40", "7a6852", "988468"])})
	for k in 26:
		puff(Vector3(rng.randf_range(-60, 60), -6.5, rng.randf_range(-90, 12)), Vector2(24, 9), Color(0.82, 0.86, 0.84, 0.30), 0, Basis(Vector3.RIGHT, -0.7))
	for k in 16:
		puff(Vector3(rng.randf_range(-16, 16), rng.randf_range(0.8, 4), rng.randf_range(-16, 6)), Vector2(rng.randf_range(2, 5), 0.05), Color(1, 1, 1, 0.45))
	horde(165, func(x, z): return edge.call(x, z) < 0.5); squad(["colibri_vortice_1", "agnello_1", "lemure_1"], [[-3.4, -0.6], [3.4, -0.2], [2.4, 4.6]])
	light(Vector3(-8, 10, 4), "fff0d4", 0.66, "8aa0b0", 0.62, "a4b4b2", 0.005); sky("cfd2be", "8cb0ba", "4a8098", "e4e8de")
func arch(o: Vector3, turn: float, s: float) -> void:
	var b := Basis(Vector3.UP, turn); var p := []; var r := []
	for k in 9:
		var a := PI * k / 8
		p.append(o + b * Vector3(-cos(a) * 3.4, sin(a) * 4.4 - 0.5, 0.3 * sin(k * 2.0)) * s)
		r.append((1.35 - 0.55 * sin(a) + 0.18 * sin(k * 3.0)) * s)
	pipe("rock", p, r, 8, 0.2)

func cratere() -> void:
	terra({"soil": "25272c", "low": "33363b", "high": "474846", "path": "50483e", "stone": "3a3634", "pattern": 4, "mark": "7c5236", "heart": Vector2(5, -15), "roads": roads([[-30, 6, -3, 2], [-3, 2, 2, -8]])},
		func(x: float, z: float) -> float: var r := Vector2(x - 5, z + 15).length(); return smoothstep(27, 46, r) * 12 * (1 + n2(x, z, 4) * 0.5) - smoothstep(13, 3, r) * 1.6 + 0.9 * exp(-pow((r - 17) / 2.2, 2)) + n2(x, z, 7) * 0.5)
	var o := on(5, -15, -0.6); rock("ore", o, Vector3(3.9, 5.2, 3.4), 4); rock("ore", o + Vector3(3.2, 0, 1.4), Vector3(1.8, 2.7, 1.7), 9)
	for k in 9:
		var a := k * 0.7
		var w := Vector3(cos(a), 0, sin(a))
		shard("lit_vein", o + w * 3.0 + Vector3.UP * 0.6, o + w * 3.7 + Vector3.UP * (1.4 + k % 3 * 0.6), 0.2)
	for k in 70: # schegge di ferro: tutte puntano al meteorite
		var a := k * 2.4; var r := 9.0 + sqrt(k) * 3.1; var p := Vector2(5 + cos(a) * r, -15 + sin(a) * r)
		if p.distance_to(Vector2(0, 2)) < 5 or absf(p.x) < 5 and p.y > -8:
			continue
		var b := on(p.x, p.y, -0.3); var to := (o - b) * Vector3(1, 0, 1); var s := 0.7 + (k * 7 % 5) * 0.42; shard("ore", b, b + Vector3.UP * s * 1.9 + to.normalized() * s * 1.5, s * 0.34)
		if k % 3 == 0:
			shard("ore", b + Vector3(0.5, 0, 0.3), b + Vector3(0.5, s * 1.1, 0.3) + to.normalized() * s, s * 0.24)
	for k in 26:
		var a := k * 1.7
		rock("ore", o + Vector3(cos(a) * (4.5 + k % 5), 2.0 + (k * 5 % 11) * 0.35, sin(a) * 4 + 1), Vector3.ONE * (0.10 + 0.05 * (k % 4)), k)
	sow("rust", [4, 1], 700, Vector2(0.6, 1.1), func(x, z): return Vector2(x - 5, z + 15).length() < 9, 0.0); sprouts("rust", "4a3a32", "8a6446")
	omni(o + Vector3(0, 3, 5), Color("8fd8f0"), 2.6, 12.0)
	flags(Vector2(5, -15), 12.5); done({"ore": rocky(["4a5660", "5c6a74", "74828a"], ["20262c", "323c44", "4c5a64"], {"edge": 0.55}), "vein": paint(8, "8fe0ff", 0.9)})
	horde(165, func(x, z): return Vector2(x - 5, z + 15).length() < 6 or Vector2(x - 5, z + 15).length() > 33); squad(["tartaruga_cyborg_1", "scarabeo_1", "talpa_geode_1"], [[-3.6, 0.2], [3.2, -1.2], [2.6, 4.6]])
	light(Vector3(7, 10, -5), "bcd4e4", 0.72, "74848e", 0.60, "2c3c46", 0.008); sky("4c6470", "2a3e4a", "121e28", "40545e")

func neve() -> void:
	terra({"soil": "7488a0", "low": "8ea2b2", "high": "aebdc4", "path": "6a7480", "stone": "4c5662", "sea": 0.0, "wet": 3, "deep": "20465c", "shallow": "3f748a", "foam": "a4c0ca", "pattern": 3, "roads": roads([[-30, 7, -3, 2], [-3, 2, 6, -9], [6, -9, 24, -30]])},
		func(x: float, z: float) -> float: return clampf((Vector2((x + 14) * 0.75, z + 13).length() - 9.5 + n2(x, z, 4) * 5) * 0.22, -1.2, 0.55) + n2(x, z * 1.5, 4) * 0.8 * smoothstep(-0.2, 0.6, (Vector2((x + 14) * 0.75, z + 13).length() - 10) * 0.2))
	var o := on(8.5, -11); var b := Basis(Vector3.UP, 0.55) # lo scheletro del mammut
	var spine := []
	for k in 11:
		spine.append(o + b * Vector3(-4.8 + k * 0.96, 3.3 + 0.7 * sin(k * 0.33) - 0.10 * maxf(k - 7, 0) * (k - 7), 0))
	pipe("bone", spine, [0.10, 0.2, 0.24, 0.26, 0.28, 0.28, 0.28, 0.26, 0.24, 0.22, 0.2], 6)
	for k in range(2, 9):
		for s in [-1, 1]:
			var c: Vector3 = spine[k]
			pipe("bone", [c, c + b * Vector3(0, -0.2, s * 1.2), c + b * Vector3(0.1, -1.7, s * 1.75), c + b * Vector3(0.2, -3.0, s * 1.3)], [0.13, 0.15, 0.13, 0.05], 5)
	var h: Vector3 = spine[10] + b * Vector3(1.2, -0.4, 0)
	rock("bone", h + Vector3.DOWN * 0.8, Vector3(1.15, 1.9, 0.9), 3)
	for s in [-1, 1]:
		pipe("bone", [h + b * Vector3(0.6, -0.5, s * 0.5), h + b * Vector3(1.9, -1.7, s * 0.95), h + b * Vector3(3.4, -1.9, s * 0.9), h + b * Vector3(4.3, -0.9, s * 0.5)], [0.26, 0.24, 0.17, 0.03], 6)
		box("dark", h + b * Vector3(0.75, 0.3, s * 0.55), Vector3(0.35, 0.45, 0.35), b)
	for t in [[-14, 0, 1.3], [18, 1, 1.6], [21, -14, 1.9], [-24, 2, 1.8], [-27, -14, 2.0], [-10, -30, 2.0], [4, -34, 2.2], [14, -40, 2.4], [-22, -38, 2.4], [30, -28, 2.2], [27, -4, 1.8], [-2, -46, 2.4]]:
		tree("tall", on(t[0], t[1], -0.1), t[2], t[0], Color(0.50, 0.68, 0.74))
	for k in 34:
		var x := rng.randf_range(-28, 28)
		var z := rng.randf_range(-42, 9)
		if absf(x) > 3 or z < -5:
			rock("rock", on(x, z, -0.1), Vector3(1.1, 0.9, 1) * rng.randf_range(0.3, 1.2), k)
	for k in 7:
		var a := k * 0.9
		shard("ice", on(-14 + cos(a) * 9, -13 + sin(a) * 7, -0.2), on(-14 + cos(a) * 9.6, -13 + sin(a) * 7.4, 1.6 + k % 3 * 0.7), 0.5)
	sow("dry", [7], 40, Vector2(1.6, 3.0), func(x, z): return absf(x) < 5 and z > -6); sprouts("dry", "3c3a44", "6c6a74"); sow("tuft", [4, 1], 520, Vector2(0.6, 1.1), func(_x, _z): return false, 0.06); sprouts("tuft", "66707a", "a4acac")
	flags(Vector2(8, -11), 10.5); done({"rock": rocky(["a4b4bc", "b4c2c8", "c4ced0"], ["3a424e", "505a66", "6c7680"]), "ice": paint(12, "7fb4c8", 0.2), "bone": paint(12, "a09a88")})
	for k in 110:
		puff(Vector3(rng.randf_range(-16, 16), rng.randf_range(0.3, 9), rng.randf_range(-20, 9)), Vector2.ONE * rng.randf_range(0.06, 0.14), Color(1, 1, 1, 0.8))
	horde(165, func(x, z): return Vector2(x - 8.5, z + 11).length() < 4.5); squad(["furetto_mascherato_1", "coniglio_1", "tartaruga_cyborg_1"], [[-3.4, 0.4], [3.4, -0.8], [2.2, 4.6]])
	light(Vector3(-8, 9, -3), "dce6f0", 0.55, "8094a6", 0.58, "7c8e9c", 0.012); sky("a0aeb4", "74889a", "475c70", "b8c4c8")

func costa() -> void:
	terra({"soil": "6a5c42", "low": "82714f", "high": "a08c62", "path": "8a7a5a", "stone": "565048", "sea": 0.0, "deep": "123c48", "shallow": "2c6a70", "foam": "b4c0aa", "pattern": 1, "roads": roads([[-30, 9, -2, 3], [-2, 3, 20, 8]])},
		func(x: float, z: float) -> float: return clampf((z + 17 + sin(x * 0.16) * 4 + x * 0.12) * 0.06, -1.5, 0.75) + n2(x, z * 0.7, 6) * 0.30 - maxf(0, 1.0 - Vector2(x + 11, (z + 1) * 1.3).length() * 0.24) * 1.3 - maxf(0, 1.0 - Vector2(x - 15, (z - 4) * 1.3).length() * 0.30) * 1.2 - maxf(0, 1.0 - Vector2(x + 19, (z + 8) * 1.2).length() * 0.26) * 1.2)
	var o := on(6, -11.5, 0.3); var b := Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, 0.24) # il relitto
	pipe("plank", [o + b * Vector3(-7.5, 1.4, 0), o + b * Vector3(-6, 0.0, 0), o + b * Vector3(5.5, 0, 0), o + b * Vector3(7, 2.8, 0)], [0.2, 0.28, 0.28, 0.2], 5)
	for k in 12:
		var x := -5.6 + k * 1.0; var w := 2.6 * sqrt(maxf(1 - pow((k - 5.5) / 7.0, 2), 0.05))
		for s in [-1, 1]:
			var broken := 1.0 if (k * 7 + s) % 5 else 0.55; pipe("plank", [o + b * Vector3(x, 0, 0), o + b * Vector3(x, 0.5, s * w * 0.75), o + b * Vector3(x, 1.7 * broken + 0.5, s * w), o + b * Vector3(x, 3.3 * broken + 0.3, s * w * 1.02)], [0.17, 0.17, 0.14, 0.08], 5)
	for s in [-1, 1]:
		for r in 4:
			if (r + s) % 4 != 2:
				for k in 9:
					var w := 2.7 * sqrt(maxf(1 - pow((k - 4.2) / 6.2, 2), 0.05))
					if (k * 3 + r) % 7:
						box("plank", o + b * Vector3(-4.7 + k * 1.0, 0.6 + r * 0.42, s * (w * (0.78 + r * 0.08))), Vector3(1.0, 0.34, 0.07), b)
	tube("plank", [o + b * Vector3(-0.5, 0, 0), o + b * Vector3(1.6, 8.0, 1.4)], 0.16, 7); tube("plank", [o + b * Vector3(-0.6, 5.0, 2.6), o + b * Vector3(2.4, 5.9, -1.0)], 0.09, 5)
	for q in [[21, -26, 3.4, 8], [-16, -28, 3.0, 7], [-24, -38, 4.4, 12], [8, -44, 4.2, 12], [30, -44, 5, 14], [-2, -34, 2.0, 4.5], [24, -7, 2.2, 3.6], [-24, 6, 2.6, 4.2]]:
		rock("cliff", on(q[0], q[1], -0.8), Vector3(q[2], q[3], q[2] * 0.9), int(q[3] * 3 + q[0]))
	for k in 60:
		var x := rng.randf_range(-26, 26)
		var z := rng.randf_range(-22, 10)
		if absf(x) > 3 or z < -4:
			rock("cliff", on(x, z, -0.1), Vector3(1.2, 0.8, 1) * rng.randf_range(0.15, 0.8), k)
	sow("sea", [0, 1], 700, Vector2(0.8, 1.6), func(x, z): return up.call(x, z) < 0.45, 0.05); sprouts("sea", "5c6438", "a09c5c"); sow("kelp", [4], 520, Vector2(0.7, 1.3), func(x, z): return up.call(x, z) > 0.42); sprouts("kelp", "23382e", "4c6a48")
	flags(Vector2(5, -8), 10.5); done({"cliff": rocky(["6a6454", "7c7564", "908876"], ["3c3a38", "545048", "706a5c"])})
	horde(165, func(x, z): return up.call(x, z) < -0.5 or absf((x - 6) * 0.48 + (z + 11.5) * 0.88) < 3.2 and absf(x - 6) < 7.5); squad(["cavalluccio_1", "lemure_1", "barracuda_1"], [[-3.6, 0.2], [3.4, -0.6], [2.4, 4.6]])
	light(Vector3(8, 9, 2), "fff0d0", 0.80, "8098a0", 0.60, "98a8a4", 0.006); sky("c0c4b0", "8ca6a6", "4e7a86", "d8dccc")

func grano() -> void:
	var lanes := func(x: float, z: float) -> bool: return absf(x + sin(z * 0.12) * 1.5) < 2.3 or absf(z + 9 + sin(x * 0.1) * 1.4) < 1.9 or absf(z + 30) < 1.6 or absf(x - 21) < 1.5 or absf(x + 20) < 1.5 or Vector2(x - 8.5, z + 9.5).length() < 6.3 or Vector2(x, z - 2).length() < 4.4 or z > 4.0 and absf(x + 9) < 3.2
	terra({"soil": "33291f", "low": "44362a", "high": "574633", "path": "665442", "stone": "5a4834", "pattern": 5, "roads": roads([[-0.5, 14, 0, -50], [-34, -9, 34, -9], [21, 12, 21, -50], [-20, 12, -20, -50], [-34, -30, 34, -30]])}, func(x: float, z: float) -> float: return n2(x, z, 3) * 1.1)
	for k in 15500: # il grano, a campi
		var x := rng.randf_range(-36, 36)
		var z := rng.randf_range(-54, 13)
		if not lanes.call(x, z) and n2(x, z, 9.0) > -0.42:
			plant("wheat" + str(k % 3), [0, 1][k % 2], on(x, z), rng.randf_range(1.0, 1.5))
	for k in 3:
		sprouts("wheat" + str(k), ["5c4a26", "68542c", "746032"][k], ["b89a50", "ccb062", "a88c48"][k])
	sow("poppy", [5], 260, Vector2(0.9, 1.3), func(x, z): return not lanes.call(x, z)); sprouts("poppy", "55602c", "8a8a44", "c0301c")
	var o := on(9, -11.5); var b := Basis(Vector3.UP, -0.35) # il granaio
	box("plank", o + b * Vector3(0, 1.6, 0), Vector3(5.4, 3.4, 4.2), b)
	box("dark", o + b * Vector3(-0.4, 1.2, 2.12), Vector3(1.8, 2.3, 0.05), b)
	for x in [-1.4, 0.6]:
		box("wood", o + b * Vector3(x, 1.2, 2.16), Vector3(0.16, 2.5, 0.12), b)
	for s in [-1, 1]:
		box("straw" if s < 0 else "roof", o + b * Vector3(s * 1.55, 4.15, 0), Vector3(3.9, 0.22, 4.9), b * Basis(Vector3.BACK, -s * 0.62))
		for x in [-2.2, -1.1, 0, 1.1, 2.2]:
			box("plank", o + b * Vector3(x, 3.5 + 0.4 * (2.2 - absf(x)), 2.0), Vector3(1.0, 1.1 + 0.6 * (2.2 - absf(x)), 0.12), b)
	for q in [[4.2, -6.4, 0.4], [5.2, -13.5, 1.4], [13.8, -7.2, 0.9], [-8.5, 5.5, 0.2], [-15, -9.4, 1.2], [21, -20, 0.5], [-20, -24, 0.9]]:
		var c := on(q[0], q[1], 0.8)
		var w := Vector3(cos(q[2]), 0, sin(q[2])) * 0.75
		pipe("straw", [c - w, c + w], [0.92, 0.92], 12, 0.03)
	for q in [[-7, -5.2], [15, -20], [-12, -20], [13, 2.5]]:
		scarecrow(on(q[0], q[1]))
	tree("round", on(-24, -40), 2.8, 1, Color(0.85, 0.62, 0.36)); tree("umbrella", on(26, -46), 3.0, 1, Color(0.85, 0.62, 0.36)); tree("round", on(3, -56), 2.8, 2, Color(0.85, 0.62, 0.36))
	flags(Vector2(8.5, -9.5), 7.0, 8); done({"roof": paint(12, "8a6a30")})
	horde(165, func(x, z): return Vector2(x - 9, z + 11.5).length() < 4.0 or not lanes.call(x, z) and rng.randf() < 0.55); squad(["leone_1", "tasso_occhi_1", "talpa_geode_1"], [[-3.0, 0.6], [2.8, -0.8], [1.8, 4.6]])
	light(Vector3(-9, 7, -4), "ffdca8", 0.78, "84808c", 0.66, "8a6644", 0.006); sky("e09848", "a8664a", "5c4c5a", "f0bc80")
func scarecrow(o: Vector3) -> void:
	tube("plank", [o, o + Vector3.UP * 2.7], 0.07, 5); tube("plank", [o + Vector3(-1.0, 1.9, 0), o + Vector3(1.0, 2.0, 0)], 0.05, 5); rock("straw", o + Vector3(0, 2.4, 0), Vector3(0.26, 0.6, 0.26), 3)
	for s in [-1, 1]:
		quad("cloth", o + Vector3(s * 0.05, 2.0, 0.09), o + Vector3(s * 0.95, 1.98, 0.09), o + Vector3(s * 0.75, 1.3, 0.12), o + Vector3(s * 0.05, 0.8, 0.12))
		quad("cloth", o + Vector3(s * 0.95, 1.98, 0.09), o + Vector3(s * 0.05, 2.0, 0.09), o + Vector3(s * 0.05, 0.8, 0.12), o + Vector3(s * 0.75, 1.3, 0.12))
	rock("dark", o + Vector3(0, 2.86, 0), Vector3(0.42, 0.10, 0.42), 5); rock("dark", o + Vector3(0, 2.95, 0), Vector3(0.22, 0.34, 0.22), 6)

func grotta() -> void:
	terra({"soil": "14262b", "low": "1c343a", "high": "2a4a4e", "path": "3c4a48", "stone": "24363c", "sea": 0.0, "deep": "062a34", "shallow": "0f5a62", "foam": "3fc0b4", "pattern": 2, "mark": "0b181c", "roads": roads([[-30, 6, -2, 2], [-2, 2, 6, -9], [6, -9, 26, -16]])},
		func(x: float, z: float) -> float: return clampf((Vector2((x + 13) * 0.8, z + 10).length() - 7.5 + n2(x, z, 5) * 5) * 0.24, -1.2, 0.45) + n2(x, z, 7) * 0.5 + pow(maxf(absf(x) - 27, 0), 1.4) * 0.8 + pow(maxf(-z - 40, 0), 1.3) * 0.7)
	for q in [[8.5, -11.5, 4.6, 3.4], [12.5, -8.5, 2.6, 1.9], [5.0, -15.5, 3.2, 2.3], [-20, -3, 3.6, 2.6], [20, 2, 3.4, 2.4], [-5, -27, 5.0, 3.6], [21, -26, 5.4, 4.0], [-23, -25, 4.4, 3.2], [-8.5, 1, 1.7, 1.2]]:
		mushroom(on(q[0], q[1], -0.1), q[2], q[3], true)
	for k in 60:
		var x := rng.randf_range(-26, 26)
		var z := rng.randf_range(-38, 9)
		if up.call(x, z) > 0.15 and (absf(x) > 3.4 or z < -5):
			var t := rng.randf_range(0.35, 0.95)
			mushroom(on(x, z, -0.05), t, t * 0.55, false)
	for g in [[14, -19], [-13, -20], [-9, -2.5], [25, -9], [2, -37], [16, 7]]: # i cristalli
		for k in 7:
			var a := k * 0.9
			var w := Vector3(cos(a), 0, sin(a))
			var c := on(g[0], g[1], -0.2)
			shard("crystal" if k % 3 else "lit_crystal2", c + w * 0.5, c + w * (1.3 + 0.3 * (k % 2)) + Vector3.UP * (1.3 + (k * 5 % 4) * 0.7), 0.34)
	for k in 30:
		var x := rng.randf_range(-27, 27)
		var z := rng.randf_range(-40, 9)
		if absf(x) > 4 or z < -6:
			shard("rock", on(x, z, -0.2), on(x + 0.1, z, rng.randf_range(0.9, 3.4)), rng.randf_range(0.3, 0.8))
	sow("moss", [4, 1], 1500, Vector2(0.5, 1.1), func(_x, _z): return false, 0.0); sprouts("moss", "1c4a48", "3c8478", "7ff0d8", 0.10)
	flags(Vector2(9, -11), 10); done({"rock": rocky(["2c484c", "385659", "486668"], ["17272c", "22363c", "324a50"], {"edge": 0.7}), "stem": paint(12, "7a9a8c", 0.12), "cap": paint(13, "1fa892", 0.55), "cap2": paint(12, "2a7a70", 0.25), "spot": paint(8, "a8ffe8", 1.0), "crystal": paint(12, "5a7ac0", 0.35), "crystal2": paint(8, "9fc0ff", 0.7)})
	for k in 50:
		puff(Vector3(rng.randf_range(-15, 15), rng.randf_range(0.4, 6), rng.randf_range(-20, 7)), Vector2(0.12, 0.12), Color(0.5, 1.0, 0.88, 0.8))
	horde(165, func(x, z): return up.call(x, z) < -0.5 or Vector2(x - 8.5, z + 11.5).length() < 1.6); squad(["pipistrello_1", "talpa_geode_1", "scarabeo_1"], [[-3.2, 0.2], [3.2, -0.8], [2.4, 4.6]])
	light(Vector3(5, 11, 3), "a0c8cc", 0.42, "6090a0", 0.80, "0c242a", 0.014); sky("12343a", "0c2228", "07151a", "12343a")
func mushroom(o: Vector3, tall: float, w: float, big: bool) -> void:
	pipe("stem", [o, o + Vector3(0.05, tall * 0.5, 0) * 1.0, o + Vector3(0.1, tall, 0)], [tall * 0.17, tall * 0.11, tall * 0.13], 8); var c := o + Vector3(0.1, tall, 0)
	pipe("cap" if big else "cap2", [c + Vector3.DOWN * tall * 0.05, c + Vector3.UP * tall * 0.07, c + Vector3.UP * tall * 0.22, c + Vector3.UP * tall * 0.31], [w, w * 0.96, w * 0.62, w * 0.12], 12, 0.05)
	if not big:
		return
	for k in 9:
		var a := k * 2.4
		var r := w * (0.25 + 0.06 * k)
		rock("spot", c + Vector3(cos(a) * r, tall * (0.27 - 0.022 * k), sin(a) * r), Vector3(w * 0.09, tall * 0.035, w * 0.09), k)
	omni(c + Vector3(0, -tall * 0.35, 1.0), Color("50f0d0"), 2.6, 4.0 + w * 1.6); puff(o + Vector3.UP * 0.1, Vector2(w * 3.4, w * 3.4), Color(0.25, 1.0, 0.82, 0.16), 0, Basis(Vector3.RIGHT, -PI / 2))

func go() -> void:
	var args := OS.get_cmdline_user_args(); OUT = args[0]; DIR = HERE.path_join("../../hub/sorgenti/").simplify_path() + "/"; paint_foes()
	root.size = SIZE; root.msaa_3d = Viewport.MSAA_4X; root.positional_shadow_atlas_size = 4096; RenderingServer.directional_shadow_atlas_set_size(4096, true)
	root.add_child((load("res://scenes/hd2d_filter.tscn") as PackedScene).instantiate())
	for n in args[1].split(","):
		await begin(); cards.clear(); plants.clear(); land = {}; rng.seed = hash(n); nz.seed = 11; nz.frequency = 0.02; night = false; far_tone = {"lago": "3c5a5c", "palude": "38452a", "foresta": "2c4026", "vulcano": "33211e", "altopiano": "a2b0ae", "cratere": "26343c", "neve": "7c90a0", "costa": "456c74", "grano": "80562e", "grotta": "0b1f25"}[n]; cam.position = Vector3(0, 13, 13); call(n)
		tamer(on(H.x, H.y), Vector2(0.1, -1), [Color(0.30, 0.31, 0.32), Color(0.62, 0.62, 0.60), Color(1.0, 0.94, 0.80), Color(1.0, 0.85, 0.6), 1.0], &"walk", Color(1.0, 0.68, 0.30, 0.55))
		for w in [["", 45.0, 18.5, Vector3(H.x + 1.0, 0.6, H.y - 1.2)], ["_vista", 20.0, 26.0, Vector3(H.x + 1.5, 1.2, H.y - 6)]]:
			var t := deg_to_rad(w[1]); var at: Vector3 = w[3]; aim(at + Vector3(0, sin(t), cos(t)) * w[2], at, 40.0)
			for c in cards:
				c.basis = Basis(Vector3.RIGHT, -t)
			await shot(n + w[0], 18 if w[0] == "" else 4)
	quit()
