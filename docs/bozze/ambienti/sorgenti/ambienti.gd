extends "../../hub/sorgenti/hub.gd"
# Bozza usa e getta: dieci ambienti, ognuno con una cosa che non ci dovrebbe stare. Usa gli attrezzi della bozza dell'hub.
# tools/godot.sh --fixed-fps 60 --path . --resolution 1920x1080 --script <questo file> -- <cartella>/ <nome,nome>
var HERE := (get_script() as Script).resource_path.get_base_dir() + "/"
var nz := FastNoiseLite.new()
var seas := -99.0

func own_mat(n: String, p: Dictionary) -> ShaderMaterial:
	var s := Shader.new(); s.code = FileAccess.get_file_as_string(HERE + n + ".gdshader")
	var m := ShaderMaterial.new(); m.shader = s
	for k in p: m.set_shader_parameter(k, p[k])
	return m
func soil(t: Array, s: Array, more := {}) -> ShaderMaterial:
	var p := {"top1": Color(t[0]), "top2": Color(t[1]), "top3": Color(t[2]), "side1": Color(s[0]), "side2": Color(s[1]), "side3": Color(s[2])}
	p["sea"] = seas; p.merge(more); return own_mat("land", p)
func paint(k: int, c := "ffffff", g := 0.0) -> ShaderMaterial: return mat("paint", {"kind": k, "tint": Color(c), "glow": g})
func n2(x: float, z: float, f := 1.0) -> float: return nz.get_noise_2d(x * f, z * f)

func field(key: String, high: Callable, half: float, step: float, back := 0.0, roof := false) -> void:
	var n := int(half / step)
	for i in range(-n, n):
		for j in range(-n, n):
			var p := []
			for c in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var x: float = (i + c[0]) * step; var z: float = (j + c[1]) * step - back
				x += n2(x, z, 30.0) * step * 0.5; z += n2(x + 90.0, z, 30.0) * step * 0.5
				p.append(Vector3(x, high.call(x, z), z))
			if roof: tri(key, p[2], p[1], p[0]); tri(key, p[3], p[2], p[0])
			else: tri(key, p[0], p[1], p[2]); tri(key, p[0], p[2], p[3])
# Come il masso della bozza dell'hub, ma ogni faccia guarda in fuori.
func rock(key: String, at: Vector3, size: Vector3, seed: int) -> void:
	var r := RandomNumberGenerator.new(); r.seed = seed; var rings := []
	for j in 5:
		var ring := []; var y := j / 4.0
		for i in 7:
			var a := TAU * (i + r.randf_range(-0.2, 0.2)) / 7.0 + j * 0.3; var w := (1.0 - pow(y, 2.4) * 0.72) * r.randf_range(0.8, 1.1)
			ring.append(at + Vector3(cos(a) * w * size.x, (y - 0.12) * size.y * r.randf_range(0.93, 1.05), sin(a) * w * size.z))
		rings.append(ring)
	var heart := at + Vector3.UP * size.y * 0.4; var top := at + Vector3.UP * size.y * 0.95
	var out := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		if (c - a).cross(b - a).dot((a + b + c) / 3.0 - heart) > 0.0: tri(key, a, b, c)
		else: tri(key, a, c, b)
	for i in 7:
		var j := (i + 1) % 7
		for k in 4: out.call(rings[k][i], rings[k][j], rings[k + 1][j]); out.call(rings[k][i], rings[k + 1][j], rings[k + 1][i])
		out.call(rings[4][i], rings[4][j], top)
func both(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void: quad(key, a, b, c, d); quad(key, b, a, d, c)
func blades(key: String, count: int, area: Rect2, high: Callable, tall: Vector2, lean: Vector3, skip: Callable, wide := 0.035) -> void:
	for k in count:
		var x := rng.randf_range(area.position.x, area.end.x); var z := rng.randf_range(area.position.y, area.end.y)
		if skip.call(x, z): continue
		var base := Vector3(x, high.call(x, z) - 0.03, z); var t := rng.randf_range(tall.x, tall.y) * (1.0 + n2(x, z, 9.0) * 0.5)
		for b in 3:
			var w := rng.randf_range(0, TAU); var o := Vector3(cos(w), 0, sin(w)); var s := Vector3(-o.z, 0, o.x) * wide
			var tip := base + o * t * 0.25 + lean * t + Vector3.UP * t; var at := base + o * 0.07
			tri(key + str(k % 2), at - s, tip, at + s); tri(key + str(k % 2), at + s, tip, at - s)
func pipe(key: String, pts: Array, radii: Array, n := 8) -> void: # un tronco: anelli lungo la strada
	var rings := []
	for k in pts.size():
		var w: Vector3 = ((pts[mini(k + 1, pts.size() - 1)] as Vector3) - pts[maxi(k - 1, 0)]).normalized()
		var x := w.cross(Vector3.BACK if absf(w.z) < 0.9 else Vector3.UP).normalized(); var y := x.cross(w); var ring := []
		for i in n: ring.append((pts[k] as Vector3) + (x * cos(TAU * i / n) + y * sin(TAU * i / n)) * float(radii[k]) * (1.0 + 0.12 * sin(i * 2.3 + k)))
		rings.append(ring)
	for k in pts.size() - 1:
		for i in n:
			var j := (i + 1) % n
			quad(key, rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i])
			quad(key, rings[k][j], rings[k][i], rings[k + 1][i], rings[k + 1][j])
func sheet(p: Dictionary, size := 700.0, y := 0.0) -> void:
	mirror = SubViewport.new(); mirror.size = SIZE; mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS; world.add_child(mirror)
	mirror.world_3d = root.find_world_3d(); under = Camera3D.new(); mirror.add_child(under); under.current = true; under.cull_mask = 1; under.far = 400.0
	var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(size, size); w.mesh = pm; w.layers = 2; w.position.y = y; w.cast_shadow = 0
	seas = y; p["mirror"] = mirror.get_texture(); w.material_override = own_mat("sea", p); world.add_child(w)
func sky(low: String, mid: String, high: String, cloud: String, more := {}) -> void:
	var s := MeshInstance3D.new(); var sp := SphereMesh.new(); sp.radius = 300; sp.height = 600; s.mesh = sp; s.cast_shadow = 0
	var p := {"low": Color(low), "mid": Color(mid), "high": Color(high), "cloud": Color(cloud), "cover": 0.46}; p.merge(more, true)
	s.material_override = mat("sky", p); world.add_child(s)
func sun(from: Vector3, c: String, e: float) -> void:
	var l := DirectionalLight3D.new(); l.shadow_enabled = true; l.directional_shadow_max_distance = 80; l.shadow_bias = 0.05
	l.look_at_from_position(from, Vector3.ZERO); l.light_color = Color(c); l.light_energy = e; world.add_child(l)
func hero(at: Vector3, tones: Array, act := &"walk") -> void: tamer(at, Vector2(-0.05, -1), tones, act)
func still(n: String, tall: float, at: Vector3, tint := Color.WHITE, flip := false) -> void: mob(n, tall, at, tint, flip)
func door(at: Vector3, turn: float, tall := 2.2, key := "orange") -> void:
	var b := Basis(Vector3.UP, turn) * Basis(Vector3.BACK, 0.03 * sin(at.z * 3.0)); var w := tall * 0.46
	for x in [-0.5, 0.5]: box("frame", at + b * Vector3(x * (w + 0.1), tall / 2, 0), Vector3(0.11, tall + 0.1, 0.16), b)
	box("frame", at + b * Vector3(0, tall + 0.05, 0), Vector3(w + 0.22, 0.11, 0.18), b)
	box(key, at + b * Vector3(0, tall / 2, 0), Vector3(w, tall, 0.07), b)
	for y in [0.28, 0.70]: box("frame", at + b * Vector3(0, tall * y, 0.03), Vector3(w * 0.72, tall * 0.02, 0.05), b); box("frame", at + b * Vector3(0, tall * (y + 0.17), 0.03), Vector3(w * 0.72, tall * 0.02, 0.05), b)
	box("brass", at + b * Vector3(w * 0.36, tall * 0.47, 0.08), Vector3(0.07, 0.07, 0.07), b)
func coat(at: Vector3, blow: float) -> void: # un cappotto steso, gonfio di vento
	var g := func(x: float, y: float) -> Vector3: return at + Vector3(x + maxf(-y, 0.0) * blow * 0.55, y * (1.0 - blow * 0.18), 0.045 * sin(x * 19.0))
	var rows := [[0.0, 0.24], [-0.25, 0.26], [-0.6, 0.27], [-1.0, 0.36], [-1.35, 0.44]]
	for k in rows.size() - 1:
		for i in 10:
			var u := i / 5.0 - 1; var v := (i + 1) / 5.0 - 1
			var a: Vector3 = g.call(u * rows[k][1], rows[k][0]); var b: Vector3 = g.call(v * rows[k][1], rows[k][0]); var c: Vector3 = g.call(v * rows[k + 1][1], rows[k + 1][0]); var d: Vector3 = g.call(u * rows[k + 1][1], rows[k + 1][0])
			quad("coat", a, b, c, d); quad("coat", b, a, d, c)
	for s in [-1, 1]: tube("coat", [g.call(s * 0.24, -0.04), g.call(s * 0.42, -0.35), g.call(s * 0.46, -0.78)], 0.085, 6)
	var tail := []
	for k in 7: tail.append(at + Vector3(-0.1 + k * 0.17 * (0.3 + blow), -0.06 - k * 0.14 * (1.1 - blow) + 0.05 * sin(k * 2.0), 0.12))
	tube("ocra", tail, 0.065, 5); tube("ocra", [at + Vector3(-0.2, -0.03, 0.05), at + Vector3(0, -0.09, 0.13), at + Vector3(0.2, -0.03, 0.05)], 0.085, 6)
func basic() -> Dictionary:
	return {"frame": paint(6), "orange": paint(7, "b0480f", 0.12), "brass": paint(8, "b98a34"), "iron": paint(10), "wood": paint(6), "slab": paint(5), "tile": paint(4), "brick": paint(2), "tin": paint(3),
		"dark": paint(8, "0a0b0a"), "bulb": paint(8, "fff0b0", 2.4), "glow": paint(13, "f09a30", 1.1), "sick": paint(13, "a8f050", 0.9), "static": paint(13, "8fd6e0", 1.2), "coat": paint(12, "4a5560"), "ocra": paint(12, "d08a24", 0.15),
		"white": paint(12, "e8e2d0"), "red": paint(12, "a03a22"), "leafa": paint(12, "4f7a34"), "leafb": paint(12, "38602c")}
func done(more: Dictionary) -> void:
	var m := basic(); m.merge(more, true); finish(m)

const WARM := [Color(0.42, 0.40, 0.36), Color(0.95, 0.85, 0.66), Color(1.5, 1.3, 0.95), Color(1.0, 0.75, 0.4), 1.5]
const COLD := [Color(0.42, 0.50, 0.56), Color(0.80, 0.90, 0.96), Color(1.25, 1.35, 1.40), Color(0.85, 0.95, 1.0), 1.3]
const LOW := [Color(0.34, 0.40, 0.38), Color(0.66, 0.74, 0.66), Color(1.1, 1.15, 0.95), Color(0.8, 1.0, 0.6), 1.4]

# --- I dieci posti ---------------------------------------------------------------------------
func lago() -> void:
	sheet({"own": Color("0f5a58"), "line": Color("f2c98a"), "clear": 0.86, "far_tone": Color("e9a064"), "far_from": 130.0, "lines": 0.8, "rough": 0.012})
	for k in 9:
		var z := 0.5 - k * 5.4; var x := 2.6 + sin(k * 1.1) * 1.7 - k * 0.35; var l := 0.05 * sin(k * 2.7)
		tube("iron", [Vector3(x, -0.4, z), Vector3(x + l, 2.2, z), Vector3(x + l * 2, 3.7, z), Vector3(x + l * 2 - 0.35, 4.05, z), Vector3(x + l * 2 - 0.85, 3.95, z)], 0.06, 7)
		box("iron", Vector3(x, 0.05, z), Vector3(0.3, 0.4, 0.3)); box("iron", Vector3(x + l * 2 - 0.9, 3.92, z), Vector3(0.42, 0.10, 0.3)); box("bulb", Vector3(x + l * 2 - 0.9, 3.84, z), Vector3(0.28, 0.08, 0.2))
		if k < 5: omni(Vector3(x - 0.9, 3.6, z), Color("ffd58a"), 1.6, 5.0)
		puff(Vector3(x + l * 2 - 0.9, 3.8, z + 0.1), Vector2(2.4, 2.4), Color(1.0, 0.82, 0.45, 0.30))
	var high := func(x: float, z: float) -> float: return maxf(0.55 - Vector2(x + 8.5, (z + 7.0) * 1.6).length() * 0.12, maxf(0.5 - Vector2(x - 13.0, (z + 16.0) * 1.7).length() * 0.09, 0.42 - Vector2(x + 5.5, (z - 6.5) * 1.5).length() * 0.16)) + n2(x, z, 8.0) * 0.14 - 0.12
	field("land", high, 26, 0.8, 8)
	blades("g", 900, Rect2(-14, -14, 36, 24), high, Vector2(0.5, 1.1), Vector3(0.12, 0, 0), func(x, z): return high.call(x, z) < 0.03)
	tree("willow", Vector3(-9.2, 0.25, -7.6), 2.1, 0.6, Color(1.15, 1.0, 0.72))
	for k in 11: rock("far", Vector3(-110 + k * 23 + 7 * sin(k * 3.0), -1, -135 + (k % 3) * 14), Vector3(26 + 9 * sin(k * 2.0), 7 + (k * 7) % 12, 12), k)
	done({"land": soil(["6f7a3a", "8a8c46", "a89a56"], ["8a6b42", "a5834f", "c09a5c"]), "g0": paint(12, "7c8a3c"), "g1": paint(12, "566c34"), "far": paint(8, "a8704e")})
	sky("f6b468", "d98a6a", "3f7f86", "ffe0a8", {"cover": 0.5}); sun(Vector3(-12, 5, -14), "ffb870", 1.6); env(Color("7fa7a0"), 0.75, Color("eaa468"), 0.004)
	hero(Vector3(-0.6, -0.10, 3.4), WARM); aim(Vector3(-1.4, 2.0, 9.4), Vector3(0.6, 2.0, -4), 56)
	still("medusa_ciclope_1", 1.0, Vector3(-3.4, 0.3, 0.6), Color(1.0, 0.92, 0.85)); still("axolotl_1", 0.8, Vector3(5.4, 0.02, 2.4), Color(1.0, 0.9, 0.8))

func foresta() -> void:
	var high := func(x: float, z: float) -> float: return n2(x, z, 6.0) * 0.7 + pow(absf(x) / 14.0, 2.0) * 1.2
	field("land", high, 34, 0.9, 14)
	var bases := [Vector3(-6.2, 0, -3.5), Vector3(6.8, 0, -7.5), Vector3(-10.5, 0, -12), Vector3(1.6, 0, -19), Vector3(13, 0, -16), Vector3(-4.5, 0, -28), Vector3(-17, 0, -22), Vector3(9.0, 0, -30), Vector3(-9.8, 0, 6.5), Vector3(20, 0, -27), Vector3(11.8, 0, 2.5)]
	for k in bases.size():
		var o: Vector3 = bases[k]; o.y = high.call(o.x, o.z) - 0.4; var r := 1.5 + 0.55 * (k % 3); var s := 0.6 * sin(k * 2.2)
		pipe("bark", [o, o + Vector3(0, 0.9, 0), o + Vector3(0, 2.6, 0), o + Vector3(s, 9, 0), o + Vector3(s * 1.6, 18, 0), o + Vector3(s, 34, 0)], [r * 1.75, r * 1.2, r, r * 0.86, r * 0.8, r * 0.7], 11)
		for q in 6:
			var a := q * TAU / 6 + k; var w := Vector3(cos(a), 0, sin(a))
			pipe("bark", [o + w * r * 0.6 + Vector3.UP * 1.7, o + w * r * 1.35 + Vector3.UP * 0.75, o + w * r * 2.3 + Vector3.UP * 0.15], [0.5, 0.36, 0.08], 6)
	var o := Vector3(6.8, high.call(6.8, -7.5), -7.5)
	for k in 90: # le chiome, che chiudono il cielo
		var b0: Vector3 = bases[k % bases.size()]; var a := k * 2.4; var r := 2.0 + (k * 7 % 10) * 0.75
		rock("leafa" if k % 3 else "leafb", Vector3(b0.x + cos(a) * r, 14.5 + (k * 5 % 9) * 1.1, b0.z + sin(a) * r - 1.0), Vector3(3.6, 1.7, 3.2), k + 200)
	for k in 46: # la scala antincendio che gira attorno al tronco
		var a := 1.9 - k * 0.16; var y := 0.35 + k * 0.215; var w := Vector3(cos(a), 0, sin(a)); var b := Basis(Vector3.UP, -a)
		if y > 9.2: break
		box("rail", o + w * 3.05 + Vector3.UP * y, Vector3(1.15, 0.06, 0.50), b); box("rail", o + w * 3.6 + Vector3.UP * (y + 0.5), Vector3(0.05, 1.0, 0.05), b)
		var a2 := a - 0.16; tube("rail", [o + w * 3.6 + Vector3.UP * (y + 1.0), o + Vector3(cos(a2), 0, sin(a2)) * 3.6 + Vector3.UP * (y + 1.215)], 0.035, 5)
	door(o + Vector3(-0.4, 9.2, 2.05), 0.0, 2.2); omni(o + Vector3(-0.4, 11.9, 3.0), Color("ffb050"), 3.0, 6.0); box("bulb", o + Vector3(-0.4, 11.75, 2.35), Vector3(0.3, 0.12, 0.2)); box("rail", o + Vector3(-0.4, 9.1, 2.7), Vector3(2.4, 0.08, 1.3))
	blades("g", 5200, Rect2(-16, -26, 32, 36), high, Vector2(0.3, 0.8), Vector3.ZERO, func(x, z): return absf(x - sin(z * 0.2) * 1.4) < 1.0 or n2(x, z, 14.0) < -0.12, 0.06)
	for k in 5: puff(Vector3(-7 + k * 3.6, 9, -9 - k * 2.0), Vector2(2.2 + k % 2, 26), Color(0.92, 1.0, 0.55, 0.16), 1, Basis(Vector3.BACK, -0.38))
	for k in 26: puff(Vector3(rng.randf_range(-9, 9), rng.randf_range(0.5, 5), rng.randf_range(-14, 4)), Vector2(0.16, 0.16), Color(0.95, 1.0, 0.5, 0.9))
	done({"land": soil(["2c4a22", "3d6128", "5a7c30"], ["2e2a1c", "40361f", "54452a"]), "bark": soil(["4c6a2c", "3a5426", "5c7a34"], ["33291d", "4a3a27", "644e33"], {"edge": 0.72}), "g0": paint(12, "4f7f2e"), "g1": paint(12, "33622a"), "rail": paint(10, "ffffff", 0.35), "leafa": paint(12, "3f6a2c"), "leafb": paint(12, "2a5226")})
	sky("b9c878", "7f9f58", "4f7f46", "d8e0a0"); sun(Vector3(-9, 16, 4), "f0f0b0", 1.5); env(Color("5c7a58"), 0.62, Color("6f8a50"), 0.030)
	hero(Vector3(-0.4, high.call(-0.4, 3.2), 3.2), LOW); aim(Vector3(-1.4, 1.7, 9.6), Vector3(1.4, 4.4, -5), 62)
	still("lumaca_felce_1", 1.0, Vector3(2.6, high.call(2.6, 1.4), 1.4)); still("cervo_1", 1.6, Vector3(-3.4, high.call(-3.4, -5.5), -5.5), Color(0.9, 1, 0.8), true); still("scoiattolo_1", 0.8, Vector3(-3.2, high.call(-3.2, 2.0), 2.0))

func vulcano() -> void:
	var river := func(x: float, z: float) -> float: return absf(x + 3.2 - sin(z * 0.22) * 3.0 + z * 0.10)
	var high := func(x: float, z: float) -> float: return clampf((river.call(x, z) - 1.2) * 0.55, -0.8, 0.5) + n2(x, z, 7.0) * 0.55 + maxf(-z - 18, 0) * 0.10
	field("land", high, 42, 0.9, 18)
	for i in 28: # il cono
		for k in 7:
			var g := func(a: float, t: float) -> Vector3:
				var r := lerpf(44, 5.5, pow(t, 0.7)) * (1 + 0.10 * sin(a * 7.0 + t * 3) * (1 - t * 0.6)); return Vector3(10 + cos(a) * r, -1 + t * 39 + sin(a * 5) * t * 1.5, -82 + sin(a) * r)
			var a := TAU * i / 28; var b := TAU * (i + 1) / 28; quad("cone", g.call(a, (k + 1) / 7.0), g.call(b, (k + 1) / 7.0), g.call(b, k / 7.0), g.call(a, k / 7.0)); quad("cone", g.call(b, (k + 1) / 7.0), g.call(a, (k + 1) / 7.0), g.call(a, k / 7.0), g.call(b, k / 7.0))
	for q in [[0.0, 0], [0.7, 1]]:
		var p := []
		for k in 25: var t := k / 24.0; var a: float = PI / 2 + q[1] * 0.75 - 0.2 + 0.10 * sin(t * 9.0 + q[0]) + 0.04 * sin(t * 31.0); var r := lerpf(44, 5.5, pow(1 - t, 0.7)) * 1.03; p.append(Vector3(10 + cos(a) * r, -1 + (1 - t) * 39, -82 + sin(a) * r))
		var rr := []
		for k in 25: rr.append(0.55 + 0.45 * absf(sin(k * 1.7 + q[0])) + k * 0.02)
		pipe("hot", p, rr, 5)
	for k in 10: puff(Vector3(10 + k * 3.4 + sin(k) * 3, 41 + k * 4.2, -84), Vector2(24 + k * 5, 18 + k * 4), Color(0.13, 0.10, 0.11, 0.85)); 
	puff(Vector3(10, 41, -80), Vector2(34, 22), Color(1.0, 0.35, 0.08, 0.5))
	for k in 26: rock("land", Vector3(rng.randf_range(-20, 20), 0, rng.randf_range(-32, 2)) + Vector3(0, -0.1, 0), Vector3(1, rng.randf_range(1.4, 3.4), 1) * rng.randf_range(0.4, 1.3), k) if k % 5 != 0 else rock("land", Vector3(-17 + k * 1.4, 0, -14), Vector3(1.6, 5.5, 1.5), k)
	var o := Vector3(3.6, 0.35, -3.2) # l'ascensore
	for x in [-0.8, 0.8]:
		for z in [-0.8, 0.8]: box("rail", o + Vector3(x, 1.4, z), Vector3(0.10, 2.8, 0.10))
	for y in [0.05, 2.8]: box("rail", o + Vector3(0, y, 0), Vector3(1.8, 0.12, 1.8))
	for k in 6:
		for s in [-1, 1]: tube("rail", [o + Vector3(s * 0.8, 0.1 + k * 0.45, -0.8), o + Vector3(s * 0.8, 0.55 + k * 0.45, 0.8)], 0.02, 4)
		tube("rail", [o + Vector3(-0.8 + k * 0.32, 0.1, -0.8), o + Vector3(-0.8 + k * 0.32, 2.75, -0.8)], 0.02, 4)
	for k in 4: tube("rail", [o + Vector3(-0.78 + k * 0.11, 0.1, 0.82), o + Vector3(-0.78 + k * 0.11, 2.75, 0.82)], 0.022, 4)
	box("sick", o + Vector3(0, 2.68, 0), Vector3(0.9, 0.07, 0.35)); omni(o + Vector3(0, 2.3, 0.2), Color("c8ff80"), 3.4, 5.5); omni(o + Vector3(-0.2, 1.2, 1.4), Color("c8ff80"), 1.4, 3.0)
	for x in [-0.12, 0.12]: tube("rail", [o + Vector3(x, 2.85, 0), o + Vector3(x, 70, 0)], 0.028, 5)
	for z in [2.0, -4.0, -11.0]: omni(Vector3(-3.4, 0.7, z), Color("ff6a20"), 3.4, 7.0)
	for k in 60: puff(Vector3(rng.randf_range(-10, 10), rng.randf_range(0.2, 7), rng.randf_range(-12, 6)), Vector2(0.09, 0.09), Color(1.0, 0.55, 0.15, 0.9) if k % 3 == 0 else Color(0.75, 0.68, 0.62, 0.7))
	done({"land": soil(["2b2523", "3a302c", "4d4039"], ["1d1918", "2b2321", "3b2d27"], {"hot": Color("ff5a14"), "hot_under": -0.42}), "cone": soil(["3a2c29", "4a3631", "5a413a"], ["2c2122", "3c2b2a", "50382f"]), "hot": paint(8, "e8480e", 0.55), "rail": paint(10, "ffffff", 0.5)})
	sky("c0562a", "5a3834", "2a2730", "6a4640", {"cover": 0.42}); sun(Vector3(6, 9, 9), "ffd0b0", 0.9); env(Color("7a6a70"), 0.75, Color("54302a"), 0.009)
	hero(Vector3(0.3, high.call(0.3, 3.6), 3.6), WARM); aim(Vector3(-0.6, 2.4, 9.8), Vector3(1.4, 3.1, -4), 58)
	still("furetto_mascherato_1", 0.95, Vector3(2.0, high.call(2.0, 2.4), 2.4), Color(1.0, 0.85, 0.75), true); still("clamidosauro_1", 1.0, Vector3(6.6, high.call(6.6, 0.4), 0.4), Color(1.0, 0.8, 0.7))

func altopiano() -> void:
	var high := func(x: float, z: float) -> float: return n2(x, z, 5.0) * 0.5
	var mesas := [[Vector3(0, 0, 2), 11.0], [Vector3(-19, 2.5, -13), 7.0], [Vector3(17, 4.5, -18), 8.0], [Vector3(-6, 6.0, -36), 9.0], [Vector3(-33, 9, -44), 11.0], [Vector3(27, 9, -52), 12.0], [Vector3(6, 13, -72), 10.0], [Vector3(-52, 5, -30), 9.0], [Vector3(46, 3, -34), 9.0]]
	for m in mesas:
		var o: Vector3 = m[0]; var r: float = m[1]; var n := 26; var rings := []
		for lv in [[0.0, 1.0], [-0.7, 1.05], [-1.4, 0.93], [-6, 0.86], [-7, 0.93], [-14, 0.80], [-34, 0.70]]:
			var ring := []
			for i in n:
				var a := TAU * i / n; var w: float = r * lv[1] * (1 + n2(cos(a) * 9 + o.x, sin(a) * 9 + o.z, 9.0) * 0.45); ring.append(o + Vector3(cos(a) * w, lv[0] + (high.call(o.x + cos(a) * w, o.z + sin(a) * w) if lv[0] == 0.0 else 0.0), sin(a) * w))
			rings.append(ring)
		for i in n:
			var j := (i + 1) % n
			for k in 6: both("land", rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i])
			for q in 5:
				var s := func(p: Vector3, t: float) -> Vector3: var e := o.lerp(p, t); e.y = o.y + high.call(e.x, e.z); return e
				both("land", s.call(rings[0][i], q / 5.0), s.call(rings[0][j], q / 5.0), s.call(rings[0][j], (q + 1) / 5.0), s.call(rings[0][i], (q + 1) / 5.0))
	blades("g", 5200, Rect2(-10, -8, 20, 18), high, Vector2(0.3, 0.75), Vector3(0.75, -0.25, 0), func(x, z): return Vector2(x, z - 2).length() > 9.4 or absf(x + 0.6) < 0.7, 0.045)
	blades("g", 700, Rect2(-24, -18, 10, 10), func(_x, _z): return 2.5, Vector2(0.4, 0.8), Vector3(0.7, -0.2, 0), func(x, z): return Vector2(x + 19, z + 13).length() > 5.5, 0.06)
	for k in 60: puff(Vector3(rng.randf_range(-75, 75), -11 + rng.randf_range(-3, 3), rng.randf_range(-90, -8)), Vector2(rng.randf_range(16, 34), rng.randf_range(5, 10)), Color(0.86, 0.86, 0.80, 0.5))
	var a0 := Vector3(-3.9, 0, 0.9); var b0 := Vector3(5.2, 0, -0.9) # i panni stesi
	for p in [a0, b0]: tube("wood", [p, p + Vector3(0.22, 3.1, 0)], 0.09, 6); box("wood", p + Vector3(0.22, 2.9, 0), Vector3(0.09, 0.09, 1.1))
	cable("iron", a0 + Vector3(0.22, 2.95, 0), b0 + Vector3(0.22, 2.95, 0), 0.32, 0.02)
	for k in 5: var t := 0.14 + k * 0.18; coat(a0.lerp(b0, t) + Vector3(0.22, 2.95 - 0.32 * 4 * t * (1 - t), 0), 0.75 + 0.2 * sin(k * 3.0))
	for k in 16: puff(Vector3(rng.randf_range(-9, 9), rng.randf_range(0.8, 5), rng.randf_range(-6, 4)), Vector2(rng.randf_range(2, 4), 0.035), Color(1, 1, 1, 0.55))
	tree("umbrella", Vector3(-18, 2.5, -13), 2.0, 1.0, Color(1.2, 1.15, 0.9)); tree("gnarled", Vector3(16, 4.6, -17), 2.0, 2.0, Color(1.2, 1.15, 0.9))
	done({"land": soil(["7d9a3e", "98ae4c", "b9bf62"], ["8a7458", "a68c68", "c4a87c"]), "g0": paint(12, "a9b850"), "g1": paint(12, "7f9a3c"), "coat": paint(12, "55616c")})
	sky("d8d2b0", "84b4c0", "3f82a4", "e2e6dc", {"cover": 0.46}); sun(Vector3(-10, 11, 5), "ffeabc", 0.95); env(Color("8fb0bc"), 0.55, Color("c4d4c4"), 0.007)
	hero(Vector3(-0.8, high.call(-0.8, 4.4), 4.4), DAY); aim(Vector3(-0.2, 2.1, 10.6), Vector3(0.5, 2.3, -4), 58)
	still("colibri_vortice_1", 0.9, Vector3(3.3, 1.0, 3.6)); still("agnello_1", 1.1, Vector3(-4.6, high.call(-4.6, 2.2), 2.2), Color.WHITE, true)

func cratere() -> void:
	var high := func(x: float, z: float) -> float: var r := Vector2(x, (z + 12)).length(); return smoothstep(16.0, 34.0, r) * 13.0 * (1 + n2(x, z, 4.0) * 0.5) - smoothstep(12.0, 2.0, r) * 1.4 + n2(x, z, 8.0) * 0.5
	field("land", high, 48, 1.0, 16)
	for k in 44: # le schegge di ferro, tutte piegate verso il centro
		var a := k * 2.4; var r := 7.0 + (k * 7 % 23) * 0.95; var p := Vector3(cos(a) * r, 0, -12 + sin(a) * r)
		if absf(p.x) < 4.6 and p.z > -14: continue
		p.y = high.call(p.x, p.z) - 0.3; var s := 0.35 + (k % 4) * 0.22; var to := (Vector3(0, 0, -12) - p).normalized()
		pipe("ore", [p, p + Vector3.UP * s * 2.4 + to * s * 0.7, p + Vector3.UP * s * 5.2 + to * s * 2.6], [s, s * 0.7, 0.02], 5)
	var o := Vector3(0, 0.2, -12); rock("ore", o + Vector3(0, -0.6, 0), Vector3(4.2, 7.6, 3.2), 4); rock("ore", o + Vector3(3.9, -0.6, -0.6), Vector3(1.7, 2.6, 1.5), 8)
	var n := 0 # i televisori, ammucchiati contro il meteorite
	for row in [[0.45, 7, 3.7], [1.25, 6, 3.35], [2.05, 5, 3.0], [2.85, 3, 2.7], [3.55, 2, 2.4]]:
		for i in row[1]:
			n += 1; var s := 0.86 + 0.14 * sin(n * 2.3); var x: float = (i - (row[1] - 1) / 2.0) * 1.06 + 0.12 * sin(n * 4.0); var b := Basis(Vector3.UP, x * 0.17 + 0.14 * sin(n * 3.1)) * Basis(Vector3.BACK, 0.09 * sin(n * 5.0))
			var p := o + Vector3(x, row[0], row[2] - x * x * 0.10); var on := n % 5 != 2
			box("wood" if n % 2 else "slab", p, Vector3(s * 1.14, s * 0.92, s * 0.8), b); box("static" if on else "dark", p + b * Vector3(-s * 0.11, 0, s * 0.41), Vector3(s * 0.80, s * 0.70, 0.03), b); box("dark", p + b * Vector3(s * 0.44, 0.05, s * 0.41), Vector3(s * 0.15, s * 0.6, 0.03), b)
			if on: # in ogni schermo c'è lui, di spalle
				for q in [["dark", 0.0, -0.17, 0.20, 0.34], ["dark", 0.0, 0.10, 0.10, 0.13], ["ocra", 0.0, 0.03, 0.15, 0.05]]: box(q[0], p + b * Vector3(-s * 0.11 + q[1], q[2] * s, s * 0.43), Vector3(q[3] * s, q[4] * s, 0.03), b)
	omni(o + Vector3(0, 2.4, 4.6), Color("8fe0f0"), 4.0, 11.0); omni(o + Vector3(-3, 1.2, 4.0), Color("8fe0f0"), 2.0, 7.0)
	for k in 12: puff(Vector3(sin(k * 2.0) * 6, 0.8 + k % 3, -9 - k % 5), Vector2(8, 2.4), Color(0.45, 0.62, 0.68, 0.10))
	for k in 30: var a := k * 1.7; rock("ore", o + Vector3(cos(a) * (4 + k % 5), 1.5 + (k * 5 % 11) * 0.45, sin(a) * 3 + 2), Vector3.ONE * (0.06 + 0.03 * (k % 4)), k)
	done({"land": soil(["4a4642", "5e554c", "77665a"], ["3a2f2c", "523e35", "6e4c3a"]), "ore": soil(["39424a", "4c5862", "65727c"], ["20262c", "303840", "46505a"]), "static": paint(13, "7fc4d0", 0.55)})
	sky("3f6470", "22404e", "0b1a24", "3a5a66", {"stars": 1.0, "cover": 0.55}); sun(Vector3(8, 12, -8), "a8c8d8", 0.9); env(Color("56747e"), 0.7, Color("284450"), 0.010)
	hero(Vector3(-0.3, high.call(-0.3, 1.8), 1.8), COLD); aim(Vector3(-1.4, 2.3, 7.6), Vector3(0.6, 2.4, -8), 52)
	still("tartaruga_cyborg_1", 1.0, Vector3(2.9, high.call(2.9, 0.4), 0.4), Color(0.75, 0.85, 0.9)); still("scarabeo_1", 0.9, Vector3(-3.8, high.call(-3.8, -1.2), -1.2), Color(0.75, 0.85, 0.9), true)

func neve() -> void:
	var high := func(x: float, z: float) -> float: return n2(x, z * 1.6, 2.6) * 1.3 * smoothstep(1.0, 7.0, absf(x) + maxf(-z - 8, 0) * 0.4) + maxf(-z - 16, 0) * 0.05
	field("land", high, 44, 1.0, 18)
	for k in 9: rock("cliff", Vector3(-48 + k * 12, -2, -46 - (k * 5 % 9)), Vector3(9, 20 + (k * 7) % 12, 7), k + 30)
	for k in 15: var x := -7.5 + k * 1.05; var t := 13.0 + 2 * sin(k * 2.2); pipe("ice", [Vector3(x, t, -37.5), Vector3(x + 0.1, t * 0.55, -36.4), Vector3(x, -0.5, -35.8 + sin(k * 3.0))], [0.9, 0.7, 1.1], 6)
	var o := Vector3(2.6, 0.0, -4.4); var b := Basis(Vector3.UP, -0.32) # il pezzo di facciata
	for part in [[-1.9, 1.9, 1.0, 3.8], [1.95, 1.9, 0.9, 3.8], [0.05, 0.45, 2.9, 0.9], [0.05, 3.2, 2.9, 1.2]]: box("brick", o + b * Vector3(part[0], part[1], 0), Vector3(part[2], part[3], 0.34), b)
	for k in 7: box("brick", o + b * Vector3(-2.2 + k * 0.72, 3.85 + 0.28 * absf(sin(k * 2.7)), 0), Vector3(0.6, 0.5 * absf(sin(k * 2.7)) + 0.2, 0.33), b)
	box("glow", o + b * Vector3(0.05, 1.75, 0.02), Vector3(2.9, 1.75, 0.06), b); box("frame", o + b * Vector3(0.05, 1.75, 0.10), Vector3(0.08, 1.75, 0.08), b); box("frame", o + b * Vector3(0.05, 2.0, 0.10), Vector3(2.9, 0.07, 0.08), b)
	for y in [0.88, 2.64]: box("frame", o + b * Vector3(0.05, y, 0.12), Vector3(3.1, 0.12, 0.22), b)
	box("white", o + b * Vector3(0.05, 0.98, 0.24), Vector3(3.1, 0.12, 0.26), b); pass
	box("dark", o + b * Vector3(-0.35, 1.45, 0.06), Vector3(0.34, 0.95, 0.02), b); rock("dark", o + b * Vector3(-0.35, 1.88, 0.06), Vector3(0.17, 0.32, 0.03), 3) # chi guarda fuori
	omni(o + b * Vector3(0.1, 1.7, 1.5), Color("ffa040"), 5.0, 7.5); omni(o + b * Vector3(0.1, 0.8, 3.4), Color("ffa040"), 1.6, 5.0)
	for k in 13: box("print", Vector3(-0.5 + 0.17 * (1 if k % 2 else -1) + k * 0.10, high.call(0, 3 - k * 0.55) + 0.035, 3.0 - k * 0.52), Vector3(0.15, 0.03, 0.30))
	for t in [[-6.5, -5, 2.1], [-9.5, -11, 2.6], [9.5, -9, 2.5], [-13, -4, 2.2], [12.5, -16, 2.8], [-5, -19, 2.4], [7.0, -20, 2.5], [-9.0, 3.0, 1.9]]: tree("tall", Vector3(t[0], high.call(t[0], t[1]) - 0.1, t[1]), t[2], t[0], Color(0.95, 1.25, 1.4))
	for k in 170: puff(Vector3(rng.randf_range(-11, 11), rng.randf_range(0.1, 8), rng.randf_range(-14, 7)), Vector2.ONE * rng.randf_range(0.05, 0.12), Color(1, 1, 1, 0.95))
	done({"land": soil(["7f98a6", "94aab4", "aebfc4"], ["8398a6", "9db0bc", "b9c8ce"]), "cliff": soil(["9fb0b6", "aebdc0", "bcc8c8"], ["46545e", "5e6e78", "7c8c94"]), "ice": paint(12, "7fb0c0", 0.15), "print": paint(8, "7f98a8")})
	sky("a4b4b6", "758e9a", "4a6272", "b8c4c6", {"cover": 0.38}); sun(Vector3(-9, 8, -4), "dce8ee", 0.62); env(Color("7f9aaa"), 0.62, Color("8fa4ac"), 0.017)
	hero(Vector3(-0.7, high.call(-0.7, 3.6), 3.6), COLD); aim(Vector3(-1.5, 2.1, 9.6), Vector3(0.9, 2.1, -5), 54)
	still("coniglio_1", 0.8, Vector3(-3.2, high.call(-3.2, 1.6), 1.6), Color(0.92, 0.97, 1.0), true); still("falena_1", 0.8, Vector3(-1.9, 2.5, -1.0), Color(1.0, 0.95, 0.85))

func palude() -> void:
	sheet({"own": Color("16261a"), "line": Color("6f8a4a"), "clear": 0.72, "far_tone": Color("6c7c50"), "far_from": 70.0, "lines": 0.35, "rough": 0.004})
	var high := func(x: float, z: float) -> float: return n2(x, z, 5.5) * 1.1 - 0.12 + maxf(0.0, 0.42 - absf(x + 0.8 - sin(z * 0.35) * 0.9) * 0.40)
	field("land", high, 34, 0.8, 12)
	for k in 15: # le mangrovie
		var o := Vector3([-5.4, 6.8, -9.5, 10.5, -3.6, 4.4, -13, 14, -7.5, 8.5, 0.5, -16, 17, -11, 12][k], 2.0 + 0.4 * sin(k), [-2.5, -5.0, -8, -10, -14, -15, -14, -3, -21, -22, -26, -4, -17, 3.5, 3.0][k]); var r := 0.42 + 0.12 * (k % 3)
		var s := sin(k * 1.9) * 0.9; pipe("bark", [o, o + Vector3(s * 0.4, 2.6, 0), o + Vector3(s, 5.5, 0.3), o + Vector3(s * 1.8, 9.0, 0)], [r, r * 0.8, r * 0.65, r * 0.4], 7)
		for q in 8: var a := q * TAU / 8 + k; var w := Vector3(cos(a), 0, sin(a)); pipe("bark", [o + Vector3.UP * 0.2, o + w * 0.9 + Vector3.UP * -0.1, o + w * 1.7 + Vector3.UP * -1.1, o + w * 2.0 + Vector3.UP * -2.5], [r * 0.6, 0.15, 0.12, 0.08], 5)
		for q in 5: var a := q * 1.3 + k; rock("leafa" if q % 2 else "leafb", o + Vector3(s * 1.6 + cos(a) * 2.2, 7.6 + sin(q * 2.0) * 0.8, sin(a) * 2.0), Vector3(2.1, 1.3, 2.0), k * 7 + q)
		for q in 9: var a := q * 0.8 + k; var x := o + Vector3(s * 1.4 + cos(a) * 2.6, 7.3, sin(a) * 2.2); tube("moss", [x, x + Vector3(0.05, -1.2 - 1.6 * absf(sin(q * 2.0)), 0)], 0.05, 4)
	var o := Vector3(2.5, 0.34, -1.8); var b := Basis(Vector3.UP, -0.50) # l'angolo di bagno
	box("tile", o + b * Vector3(0, 1.45, -1.5), Vector3(3.6, 2.9, 0.16), b); box("tile", o + b * Vector3(1.75, 1.45, 0), Vector3(0.16, 2.9, 3.0), b); box("tile", o + b * Vector3(0, -0.06, 0), Vector3(3.7, 0.14, 3.1), b)
	for k in 6: box("tile", o + b * Vector3(-1.6 + k * 0.6, 2.95 + 0.16 * absf(sin(k * 2.1)), -1.5), Vector3(0.5, 0.35, 0.15), b)
	var tub := [];
	for lv in [[0.10, 0.66, 0.30], [0.35, 0.80, 0.40], [0.66, 0.92, 0.46]]:
		var ring := [];
		for i in 14: var a := TAU * i / 14; ring.append(o + b * Vector3(0.1 + cos(a) * lv[1], lv[0], -0.85 + sin(a) * lv[2]))
		tub.append(ring)
	for i in 14:
		var j := (i + 1) % 14
		for k in 2: quad("white", tub[k + 1][i], tub[k + 1][j], tub[k][j], tub[k][i]); quad("white", tub[k + 1][j], tub[k + 1][i], tub[k][i], tub[k][j])
		tri("water", tub[1][j].lerp(tub[2][j], 0.8), tub[1][i].lerp(tub[2][i], 0.8), o + b * Vector3(0.1, 0.6, -0.85)); tri("water", tub[1][i].lerp(tub[2][i], 0.8), tub[1][j].lerp(tub[2][j], 0.8), o + b * Vector3(0.1, 0.6, -0.85))
	tube("brass", [o + b * Vector3(0.95, 1.3, -1.4), o + b * Vector3(0.95, 1.3, -1.1), o + b * Vector3(0.80, 1.2, -1.0)], 0.035, 5); box("static", o + b * Vector3(-0.9, 1.75, -1.40), Vector3(0.7, 0.9, 0.03), b)
	tube("iron", [o + b * Vector3(0, 40, 0.1), o + b * Vector3(0, 2.6, 0.1)], 0.018, 4); box("bulb", o + b * Vector3(0, 2.5, 0.1), Vector3(0.14, 0.2, 0.14), b); omni(o + b * Vector3(0, 2.3, 0.2), Color("fff0b8"), 4.0, 7.0); puff(o + b * Vector3(0, 2.5, 0.3), Vector2(2.6, 2.6), Color(1.0, 0.95, 0.6, 0.35))
	blades("g", 1500, Rect2(-12, -14, 24, 22), high, Vector2(0.5, 1.2), Vector3.ZERO, func(x, z): return high.call(x, z) < 0.05 or absf(x + 0.8 - sin(z * 0.35) * 0.9) < 0.7 or Vector2(x - 2.2, z + 0.6).length() < 3.4, 0.04)
	for k in 22: puff(Vector3(rng.randf_range(-16, 16), rng.randf_range(0.1, 1.6), rng.randf_range(-26, 0)), Vector2(rng.randf_range(8, 15), rng.randf_range(1.6, 3.2)), Color(0.72, 0.80, 0.56, 0.20))
	done({"land": soil(["35431f", "485628", "5f6a34"], ["2a2618", "3a3320", "4c412a"]), "bark": soil(["4a4a2a", "5a5832", "6a663c"], ["2b271c", "3c3526", "524733"]), "moss": paint(12, "6f7f40"), "g0": paint(12, "6a7f3a"), "g1": paint(12, "46602e"), "water": paint(13, "8fd0b8", 0.4), "static": paint(13, "4f6a60", 0.1), "tile": paint(4, "ffffff", 0.12)})
	sky("aab072", "77885a", "44583f", "c4c88a", {"cover": 0.4}); sun(Vector3(-7, 12, -6), "dfe6a0", 0.95); env(Color("6f8060"), 0.72, Color("7d8c5a"), 0.026)
	hero(Vector3(-0.6, maxf(high.call(-0.6, 3.4), 0.05), 3.4), LOW); aim(Vector3(-1.4, 1.9, 9.4), Vector3(1.0, 2.1, -5), 56)
	still("lombrico_1", 0.9, Vector3(-3.4, 0.1, 1.2), Color(0.9, 0.95, 0.8), true); still("medusa_ciclope_1", 0.9, Vector3(-3.8, 0.5, -4.6), Color(0.85, 0.95, 0.8))

func marea() -> void:
	sheet({"own": Color("5f7f78"), "line": Color("f4f0dc"), "clear": 0.62, "far_tone": Color("b4bfb2"), "far_from": 150.0, "lines": 1.2, "rough": 0.01}, 300.0)
	var high := func(x: float, z: float) -> float: return clampf((z + 9.0 + sin(x * 0.22) * 3.0) * 0.045, -0.5, 1.4) + n2(x, z * 0.4, 6.0) * 0.16 - maxf(0, 0.22 - absf(n2(x, z * 0.5, 2.6)) * 1.6)
	field("land", high, 44, 0.8, 14)
	for k in 13: var z := 16.0 - k * 7.5; rock("cliff", Vector3(-23.0 - k * 1.5 - 3 * sin(k * 1.7), -2, z), Vector3(9, 17 + 4 * sin(k * 2.4), 7), k + 60)
	for q in [[13, -30, 3.5, 12], [21, -44, 5, 18], [5, -58, 4, 13], [32, -34, 3, 8], [-6, -46, 2.4, 7], [40, -62, 6, 15]]: rock("cliff", Vector3(q[0], -1.2, q[1]), Vector3(q[2], q[3], q[2]), q[3])
	var door_x := func(k: int) -> float: return 3.0 - k * 1.02 + 0.3 * sin(k * 2.1)
	for k in 13: # le porte, in fila fino al mare
		var z := 1.4 - k * 2.5; var x: float = door_x.call(k); door(Vector3(x, high.call(x, z) - 0.12 - k * 0.03, z), 0.13 * sin(k * 1.7) - 0.16, 2.2, "orange" if k != 3 else "open")
	omni(Vector3(door_x.call(3) - 0.4, 1.2, -5.0), Color("ffb050"), 3.0, 5.0)
	for k in 40: var x := rng.randf_range(-14, 12); var z := rng.randf_range(-9, 8); rock("lit_stone", Vector3(x, high.call(x, z) - 0.02, z), Vector3(1.3, 0.8, 1.0) * rng.randf_range(0.10, 0.34), k)
	for k in 14: puff(Vector3(-40 + k * 8, 1.0, -60 - k % 4 * 8), Vector2(30, 5), Color(0.95, 0.95, 0.86, 0.28))
	done({"land": soil(["7f6e50", "95835f", "a89672"], ["8a7450", "a48c62", "bca47a"]), "cliff": soil(["7f8a4a", "93995a", "a9a86a"], ["4f4c44", "6b655a", "8c8372"]), "open": paint(13, "ffc060", 1.3), "stone": paint(5)})
	sky("d0ccb4", "9cb4ae", "5a8890", "dcdccc", {"cover": 0.42}); sun(Vector3(9, 10, 3), "fff0cc", 0.95); env(Color("8ea6a2"), 0.6, Color("b4bcac"), 0.009)
	hero(Vector3(-2.7, high.call(-2.7, 3.6), 3.6), DAY); aim(Vector3(-1.6, 2.1, 9.8), Vector3(1.6, 1.9, -6), 56)
	still("cavalluccio_1", 1.0, Vector3(-6.4, 0.7, -1.6), Color.WHITE, true); still("lemure_1", 1.05, Vector3(-4.9, high.call(-4.9, 1.8), 1.8), Color.WHITE, true)

func prato() -> void:
	var high := func(x: float, z: float) -> float: return n2(x, z, 2.4) * 1.4 * smoothstep(4.0, 16.0, absf(x) + absf(z)) + maxf(-z - 20, 0) * 0.06
	field("land", high, 50, 1.2, 20)
	var path := func(x: float, z: float) -> bool: return (absf(x + 0.4 - sin(z * 0.25) * 1.2) < 1.35 and z > -4.5) or Vector2(x - 1.2, z + 4.4).length() < 3.7 or z > 5.4
	blades("g", 15000, Rect2(-20, -32, 40, 44), high, Vector2(0.85, 1.35), Vector3(0.14, 0, 0), path, 0.045)
	for k in 1100:
		var x := rng.randf_range(-14, 14); var z := rng.randf_range(-22, 7)
		if path.call(x, z): continue
		rock("poppy" if k % 5 == 0 else "ear", Vector3(x + 0.25, high.call(x, z) + rng.randf_range(0.9, 1.35), z), Vector3(0.03, 0.11, 0.03) if k % 5 else Vector3(0.08, 0.05, 0.08), k % 9)
	var o := Vector3(1.3, high.call(1.3, -4.6), -4.6); var b := Basis(Vector3.UP, 0.42) # il letto rifatto
	box("wood", o + b * Vector3(0, 0.80, -1.05), Vector3(1.7, 1.25, 0.10), b); box("wood", o + b * Vector3(0, 0.48, 1.05), Vector3(1.7, 0.70, 0.10), b); box("wood", o + b * Vector3(0, 0.34, 0), Vector3(1.6, 0.16, 2.1), b)
	box("white", o + b * Vector3(0, 0.52, 0), Vector3(1.52, 0.26, 2.0), b); box("ocra", o + b * Vector3(0, 0.58, 0.32), Vector3(1.62, 0.24, 1.42), b); box("white", o + b * Vector3(0, 0.66, -0.42), Vector3(1.60, 0.08, 0.22), b); box("white", o + b * Vector3(0, 0.74, -0.76), Vector3(0.9, 0.20, 0.42), b * Basis(Vector3.RIGHT, 0.3))
	for q in 4: box("wood", o + b * Vector3(-0.8 if q % 2 else 0.8, 0.3, -1.05 if q < 2 else 1.05), Vector3(0.12, 0.7, 0.12), b)
	var l := o + b * Vector3(-1.35, 0, -0.75); box("wood", l + Vector3.UP * 0.34, Vector3(0.55, 0.68, 0.5), b); tube("brass", [l + Vector3.UP * 0.68, l + Vector3.UP * 1.0], 0.03, 5); pipe("shade", [l + Vector3.UP * 0.98, l + Vector3.UP * 1.32], [0.27, 0.15], 9)
	omni(l + Vector3(0.1, 1.15, 0.3), Color("ffbe60"), 4.4, 6.5); puff(l + Vector3(0, 1.15, 0.2), Vector2(2.4, 2.4), Color(1.0, 0.78, 0.35, 0.45))
	tree("round", Vector3(-15, 1, -26), 3.0, 0.5, Color(1.3, 1.0, 0.6)); tree("umbrella", Vector3(17, 1.2, -34), 3.2, 0.5, Color(1.3, 1.0, 0.6))
	for k in 6: rock("far", Vector3(-80 + k * 32, -4, -120), Vector3(26, 13 + k * 5 % 9, 14), k)
	for k in 30: puff(Vector3(rng.randf_range(-9, 9), rng.randf_range(1.2, 4.5), rng.randf_range(-12, 5)), Vector2(0.12, 0.12), Color(1.0, 0.88, 0.5, 0.95))
	done({"land": soil(["6f5a28", "8a7032", "a5883e"], ["6a5230", "80643a", "967846"]), "g0": paint(12, "d0a23c"), "g1": paint(12, "a67c2c"), "ear": paint(12, "ecc45c", 0.1), "poppy": paint(12, "c8381c", 0.2), "shade": paint(13, "ffc860", 1.5), "far": paint(8, "b06a3a"), "ocra": paint(12, "7c2f22", 0.1)})
	sky("ffc262", "e88a4a", "7a5a5a", "ffe0a0", {"cover": 0.42, "moon_way": Vector3(-0.5, 0.13, -1.0)}); sun(Vector3(-9, 4.6, -14), "ffb050", 1.6); env(Color("a08a70"), 0.75, Color("eca85a"), 0.010)
	hero(Vector3(-0.5, high.call(-0.5, 3.6), 3.6), WARM); aim(Vector3(-1.2, 3.1, 9.4), Vector3(0.5, 1.3, -5), 52)
	still("leone_1", 1.05, Vector3(1.9, high.call(1.9, 2.6), 2.6), Color(1.0, 0.92, 0.8)); still("tasso_occhi_1", 1.0, Vector3(-1.9, high.call(-1.9, -2.4), -2.4), Color(1.0, 0.88, 0.75), true)

func grotta() -> void:
	sheet({"own": Color("06242a"), "line": Color("50e0d0"), "clear": 0.85, "far_tone": Color("0a2026"), "far_from": 80.0, "lines": 0.4})
	var high := func(x: float, z: float) -> float: return clampf((absf(x - 4.6 - sin(z * 0.2) * 2.2) - 2.2) * 0.4, -0.5, 0.45) + n2(x, z, 7.0) * 0.5 + pow(maxf(absf(x) - 11, 0), 1.5) * 0.9
	field("land", high, 34, 0.9, 14); field("land", func(x, z): return 13.5 - pow(maxf(absf(x) - 8, 0) , 1.5) * 0.5 + n2(x, z, 6.0) * 3.0, 34, 1.4, 14, true)
	for k in 46: var x := rng.randf_range(-16, 16); var z := rng.randf_range(-34, 4); var t := rng.randf_range(1.5, 6.5); pipe("land", [Vector3(x, 14.5, z), Vector3(x, 13 - t * 0.4, z), Vector3(x + 0.1, 13 - t, z)], [t * 0.22, t * 0.13, 0.02], 6)
	for k in 5: var p := Vector3([-9, 11, -13, 9.5, -5][k], -1, [-13, -10, -24, -25, -31][k]); pipe("land", [p, p + Vector3(0, 3, 0), p + Vector3(0.3, 8, 0), p + Vector3(0, 15, 0)], [2.2, 1.2, 1.0, 2.6], 9)
	for k in 44: # i funghi che fanno luce
		var x := rng.randf_range(-12, 12); var z := rng.randf_range(-24, 3.5); var y: float = high.call(x, z)
		if y < 0.08 or (absf(x + 0.5) < 1.6 and z > -6) or Vector2(x + 2.9, z + 4).length() < 2.2: continue
		var t := rng.randf_range(0.4, 1.3) * (2.6 if k % 9 == 0 else 1.0); var w := t * 0.55
		pipe("stem", [Vector3(x, y - 0.1, z), Vector3(x + 0.06, y + t * 0.6, z), Vector3(x + 0.1, y + t, z)], [t * 0.12, t * 0.08, t * 0.09], 6); pipe("cap", [Vector3(x + 0.1, y + t * 0.92, z), Vector3(x + 0.1, y + t * 1.05, z), Vector3(x + 0.1, y + t * 1.35, z)], [w, w * 0.92, 0.04], 9)
		if k % 9 == 0: omni(Vector3(x, y + t * 0.8, z + 0.5), Color("50f0d8"), 2.6, 7.0)
		puff(Vector3(x + 0.1, y + t, z + 0.1), Vector2.ONE * t * 2.4, Color(0.3, 1.0, 0.88, 0.20))
	var o := Vector3(-2.9, high.call(-2.9, -4.0) - 0.05, -4.0); var b := Basis(Vector3.UP, 0.42) # il distributore
	box("red", o + b * Vector3(0, 1.15, 0), Vector3(1.35, 2.3, 0.9), b); box("glow2", o + b * Vector3(-0.17, 1.42, 0.44), Vector3(0.86, 1.5, 0.05), b); box("dark", o + b * Vector3(-0.17, 0.35, 0.45), Vector3(0.8, 0.26, 0.04), b)
	for k in 5: box("iron", o + b * Vector3(-0.17, 0.80 + k * 0.31, 0.48), Vector3(0.86, 0.03, 0.05), b)
	for k in 20: box(["ocra", "red", "leafa", "static"][k * 7 % 4], o + b * Vector3(-0.52 + (k % 5) * 0.175, 0.91 + floorf(k / 5.0) * 0.31, 0.485), Vector3(0.09, 0.19, 0.04), b)
	box("static", o + b * Vector3(0.44, 1.55, 0.46), Vector3(0.22, 0.12, 0.03), b); box("dark", o + b * Vector3(0.44, 1.25, 0.46), Vector3(0.2, 0.3, 0.03), b); omni(o + b * Vector3(-0.1, 1.4, 1.5), Color("fff2c8"), 4.6, 6.0)
	tube("iron", [o + b * Vector3(0.6, 0.3, -0.5), o + Vector3(-2.4, 0.1, -0.4), o + Vector3(-5.0, 0.6, -2.0), o + Vector3(-9.0, 3.0, -3.0)], 0.03, 5)
	done({"land": soil(["2a3f40", "365052", "466566"], ["1d2c30", "293c40", "385054"], {"edge": 0.75}), "stem": paint(12, "9fc4b4", 0.25), "cap": paint(13, "3ff0d4", 1.15), "glow2": paint(13, "fff0c0", 1.5)})
	sky("2a6a70", "0e2a30", "050e12", "0c2024"); sun(Vector3(4, 12, 6), "7fb8b8", 0.22); env(Color("5a929a"), 0.95, Color("123840"), 0.020)
	hero(Vector3(-0.3, high.call(-0.3, 3.4), 3.4), COLD); aim(Vector3(-0.2, 1.9, 9.4), Vector3(-0.2, 2.4, -5), 58)
	still("pipistrello_1", 0.9, Vector3(2.6, 3.3, -1.5), Color(0.75, 0.95, 0.95)); still("talpa_geode_1", 1.0, Vector3(1.9, high.call(1.9, 1.6), 1.6), Color(0.75, 0.95, 0.95))

func go() -> void:
	var args := OS.get_cmdline_user_args(); OUT = args[0]
	DIR = HERE.path_join("../../hub/sorgenti/").simplify_path() + "/"
	root.size = SIZE; root.msaa_3d = Viewport.MSAA_4X; root.positional_shadow_atlas_size = 4096; RenderingServer.directional_shadow_atlas_set_size(4096, true)
	var f: Hd2dFilter = load("res://scenes/hd2d_filter.tscn").instantiate(); f.config = f.config.duplicate(); f.config.sharp_half_height = 0.36; f.config.blur_pixels = 1.6; root.add_child(f)
	for n in args[1].split(","):
		await begin(); mobs.clear(); rng.seed = hash(n); nz.seed = 11; nz.frequency = 0.02; night = false; seas = -99.0
		cam.position = Vector3(0, 2, 10); call(n)
		for m in mobs: var d: Vector3 = cam.position - m.position; m.rotation.y = atan2(d.x, d.z)
		await shot(n, 20)
	quit()
