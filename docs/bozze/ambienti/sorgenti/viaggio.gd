extends "unioni.gd"
# Bozza usa e getta: la strada che esce dall'hub (si vede, non si cammina) e un accampamento sicuro in brughiera.
# Si lancia come mappe.gd; nomi: strada, campo.
var marks: Array[Vector3] = []
func blaze(at: Vector3, s := 1.0, glow := 3.2, far := 11.0) -> void:
	var c: CampConfig = (load("res://data/config/camp.tres") as CampConfig).duplicate(); c.fire_at = at
	var f := CampFire.new(); world.add_child(f); f.build(c); f.scale = Vector3.ONE * s; f.advance(1.7); omni(at + Vector3.UP * 1.2 * s, Color("ff9a48"), glow, far)
	puff(at + Vector3.UP * 0.8 * s, Vector2(5, 4) * s, Color(1.0, 0.55, 0.2, 0.22))
func smoke(at: Vector3, tall: float, w: float) -> void:
	for k in 9:
		var t := k / 8.0; var dusk := Color(0.20, 0.15, 0.17, 0.62 * (1.0 - t * 0.6)); puff(at + Vector3(sin(t * 3.0 + at.x) * w * 0.7 + t * w * 1.4, 1.0 + t * tall, 0.1 * k), Vector2(w * (0.7 + t * 1.5), tall * 0.24), dusk if land.get("sea", 0.0) < -10.0 else Color(0.86, 0.78, 0.70, 0.40 * (1.0 - t * 0.72)))
func strada() -> void:
	var line := func(z: float) -> float: return 5.0 + sin(z * 0.05 + 0.6) * 9.0
	var deep := func(x: float, z: float) -> float: return 13.0 - absf(x - line.call(z)) + n2(x, z, 5) * 5
	var edge := func(x: float, z: float) -> float: return -(z + 5.4) + n2(x, 0, 6) * 1.6 # oltre il ciglio si scende nella valle
	var road := [[1.5, 8, 1.2, -4], [1.2, -4, -4, -8.5], [-4, -8.5, 3, -13], [3, -13, -9, -21], [-9, -21, -18, -38], [-9, -21, 26, -44]]
	land_of({"sea": -19.9, "roads": roads(road)}, func(x: float, z: float) -> float:
		var e: float = edge.call(x, z); var c: float = deep.call(x, z); var h := -smoothstep(0, 12, e) * 10.0 - smoothstep(0, 1.2, e) * 1.0
		h -= (smoothstep(0, 1.5, c) * 3.4 + smoothstep(4, 5.5, c) * 3.4 + smoothstep(8, 9.5, c) * 2.4 + smoothstep(12.0, 13.0, c) * 1.0) * smoothstep(11, 17, e)
		return h + maxf(0, absf(x - 1.2) - 6.5 - smoothstep(4, -8, -z) * 0.0) * 0.55 * smoothstep(3, -2, e) + n2(x, z, 6) * 0.9 * smoothstep(10, 18, e), func(x: float, z: float) -> float: return smoothstep(-1.6, 1.4, deep.call(x, z)) * smoothstep(13, 17, edge.call(x, z)) + 0.42 * smoothstep(-0.5, 1.5, edge.call(x, z)) * smoothstep(16, 11, edge.call(x, z)))
	for q in [[-7.6, -3.2, 2.0, 3.6], [-8.8, 0.6, 2.4, 5.0], [-5.6, -5.0, 1.0, 1.3], [10.2, -3.4, 2.0, 3.8], [11.2, 0.6, 2.4, 5.4], [8.2, -5.2, 1.0, 1.4], [-12, -4.5, 2.6, 4.2], [14, -4.5, 2.6, 4.2]]:
		rock("grey", on(q[0], q[1], -0.6), Vector3(q[2], q[3], q[2] * 0.9), int(q[0] * 7 + 90))
	tree("gnarled", on(-6.0, -1.2, -0.1), 1.2, 0.6, Color(0.60, 0.58, 0.42)); tree("umbrella", on(8.8, -1.4), 1.1, 0.4, Color(0.62, 0.66, 0.44))
	for s in [[-1.5, -4.2, 0.35], [4.4, -4.5, -0.3]]: # due pali col drappo ocra: fin qui è casa
		var o := on(s[0], s[1], -0.3); tube("plank", [o, o + Vector3(s[2] * 0.3, 3.3, 0)], 0.09, 6); omni(o + Vector3(0, 2.7, 0.4), Color("ffb060"), 1.6, 4.5)
		box("lamp", o + Vector3(s[2] * 0.3, 2.75, 0.28), Vector3(0.24, 0.34, 0.24)); box("iron", o + Vector3(s[2] * 0.3, 2.98, 0.28), Vector3(0.32, 0.07, 0.32))
	var p := on(4.4, -4.5, -0.3) + Vector3(-0.09, 3.2, 0); var r := on(-1.5, -4.2, -0.3) + Vector3(0.1, 3.2, 0); cable("iron", r, p, 0.55, 0.025)
	for k in 9:
		var t := (k + 0.5) / 9; var c := r.lerp(p, t) + Vector3.DOWN * 2.2 * t * (1 - t)
		quad("ochre", c + Vector3(-0.16, 0, 0.02), c + Vector3(0.16, 0, 0.02), c + Vector3(0.12, -0.55 - 0.12 * sin(k * 2.0), 0.10), c + Vector3(-0.10, -0.50, 0.10))
	var near := func(x: float, z: float) -> bool: return edge.call(x, z) > -0.4 or road_gap(x, z) < 1.7
	sow("gr", [0, 1, 4], 2600, Vector2(0.45, 0.95), near, -0.2, Rect2(-15, -11, 32, 18)); sprouts("gr", "39452f", "8b9160"); sow("gorse", [2, 3], 200, Vector2(0.5, 0.9), near, 0.0, Rect2(-15, -11, 32, 18)); sprouts("gorse", "3a4230", "6c7048", "d8b03c")
	var low := func(x: float, z: float) -> bool: return edge.call(x, z) < 13 or deep.call(x, z) > -1.0
	sow("bush", [2, 3], 2400, Vector2(0.7, 1.5), low, 0.0, Rect2(-70, -120, 140, 92)); sprouts("bush", "2c3628", "505a3a", "b8983c")
	for k in 60:
		var x := rng.randf_range(-62, 66); var z := rng.randf_range(-112, -26)
		if deep.call(x, z) < -3 and k % 2 == 0:
			tree(["bushy", "round", "gnarled"][k % 3], on(x, z), rng.randf_range(0.7, 1.1), k, Color(0.50, 0.54, 0.38))
		elif deep.call(x, z) > 9:
			spire(x, z, rng.randf_range(0.5, 1.0), k)
	stones(Vector2(-30, -50), 4.0); stones(Vector2(38, -78), 5.0)
	for f in [[-22, -36], [line.call(-52) - 3.0, -52], [31, -42]]: # i tre falò
		var o := on(f[0], f[1]); blaze(o, 2.0, 5.0, 13.0); marks.append(o + Vector3.UP * 3.4); smoke(o + Vector3.UP * 2, 17, 1.8)
	done({"grey": rocky(["4c5838", "5e6842", "727850"], ["2c3032", "3e4242", "545850"]), "red": rocky(["7c5844", "90684e", "a67e5c"], ["54342a", "7a4a36", "9a6448"], {"edge": 0.7}), "ochre": paint(12, "b8862c"), "lamp": paint(8, "ffc870", 1.6)})
	for k in 10:
		puff(Vector3(-70 + k * 15, -7, -108 + k % 3 * 5), Vector2(44, 9), Color(0.92, 0.68, 0.46, 0.22))
	light(Vector3(-9, 7, -5), "ffcf98", 0.92, "76869a", 0.60, "b88a68", 0.0035); sky("eeb070", "a88074", "4e6272", "f0c898")
	for m in world.get_children():
		if m is MeshInstance3D and m.mesh is PlaneMesh: m.position.y = -20.2
func tent(o: Vector3, turn: float) -> void:
	var b := Basis(Vector3.UP, turn); var l := 1.5; var w := 1.15; var h := 1.75; var f := func(x: float, yy: float, z: float) -> Vector3: return o + b * Vector3(x, yy, z)
	for s in [-1, 1]:
		for k in 3: # ogni falda fa due pieghe
			var z0 := lerpf(-l, l, k / 3.0); var z1 := lerpf(-l, l, (k + 1) / 3.0); var sag := func(z: float) -> float: return 0.12 * (1.0 - absf(z) / l)
			var a: Vector3 = f.call(0, h - sag.call(z0), z0); var c: Vector3 = f.call(0, h - sag.call(z1), z1); var d: Vector3 = f.call(s * w, 0, z1); var e: Vector3 = f.call(s * w, 0, z0)
			quad("canvas" if k % 2 else "canvas2", a, c, d, e); quad("canvas" if k % 2 else "canvas2", c, a, e, d)
	tri("dark", f.call(-w, 0, -l), f.call(0, h, -l), f.call(w, 0, -l)); tri("dark", f.call(w, 0, -l), f.call(0, h, -l), f.call(-w, 0, -l))
	for z in [-l, l]:
		tube("plank", [f.call(-0.12, -0.1, z * 1.03), f.call(0.10, h + 0.3, z * 1.03)], 0.05, 5); tube("plank", [f.call(0.12, -0.1, z * 1.03), f.call(-0.10, h + 0.3, z * 1.03)], 0.05, 5)
func campo() -> void:
	var C := Vector2(3.6, -6.2) # il falò
	var home := func(x: float, z: float) -> float: return Vector2(x, z).distance_to(C)
	land_of({"soil": "2a3228", "roads": roads([[-30, 6, 0, -2], [0, -2, 3.6, -6], [3.6, -6, 30, -14], [3.6, -6, 2, -50]])}, func(x: float, z: float) -> float: return n2(x, z, 5) * 1.3 * smoothstep(6, 11, home.call(x, z)), func(_x, _z): return 0.0)
	var o := on(C.x, C.y); blaze(o, 1.25, 4.6, 12.0); smoke(o + Vector3.UP * 2.2, 7, 0.9)
	for k in 11: # i sassi attorno al fuoco
		rock("grey", o + Vector3(cos(TAU * k / 11), -0.05, sin(TAU * k / 11)) * 1.05, Vector3(0.22, 0.26, 0.2), k)
	tent(on(8.0, -9.0), -0.9); tent(on(3.0, -11.2), 0.25)
	for q in [[1.0, -8.2, 0.7], [6.6, -4.4, -0.8]]: # tronchi per sedersi
		var b := Basis(Vector3.UP, q[2]); pipe("bark", [on(q[0], q[1], 0.22) - b.x * 1.0, on(q[0], q[1], 0.24) + b.x * 1.0], [0.26, 0.24], 7)
	box("plank", on(9.4, -5.6, 0.35), Vector3(0.8, 0.7, 0.8), Basis(Vector3.UP, 0.3)); box("plank", on(10.1, -6.4, 0.3), Vector3(0.7, 0.6, 0.6), Basis(Vector3.UP, -0.4)); box("ochre", on(9.4, -5.6, 0.74), Vector3(0.5, 0.08, 0.7), Basis(Vector3.UP, 0.7))
	for k in 12: # il confine: pietre basse coi drappi del domatore
		var a := TAU * k / 12 + 0.13; var p := C + Vector2(cos(a), sin(a) * 0.92) * 9.6
		if p.distance_to(H) > 3 and road_gap(p.x, p.y) > 1.2:
			rock("grey", on(p.x, p.y, -0.15), Vector3(0.5, 1.1 + 0.3 * sin(k * 2.0), 0.4), k + 20); plant("own", 6, on(p.x + 0.7, p.y + 0.1), 2.4)
	sprouts("own", "3a2c22", "6a5440", "c08a2c")
	var area := Rect2(-34, -56, 68, 66); var keep := func(x: float, z: float) -> bool: return home.call(x, z) < 7.0 and rng.randf() < 0.75 or home.call(x, z) < 2.6
	sow("gr", [0, 1, 4], 4600, Vector2(0.8, 1.5), func(x, z): return home.call(x, z) < 9.0, -0.10, area); sprouts("gr", "39452f", "8b9160")
	sow("fresh", [0, 1, 4], 1400, Vector2(0.6, 1.1), func(x, z): return home.call(x, z) > 9.4 or keep.call(x, z), -0.3, Rect2(-8, -18, 24, 24)); sprouts("fresh", "3f5c30", "93b04c"); sow("bloom", [2, 3], 90, Vector2(0.7, 1.1), func(x, z): return home.call(x, z) > 9.4 or keep.call(x, z), -0.6, Rect2(-8, -18, 24, 24)); sprouts("bloom", "3f5c30", "6c8a44", "f0dca0")
	sow("gorse", [2, 3], 560, Vector2(0.9, 1.6), func(x, z): return home.call(x, z) < 9.6, 0.08, area); sprouts("gorse", "3a4230", "6c7048", "d8b03c")
	stones(Vector2(-14, -26), 5.0); tree("gnarled", on(12.4, -13.0), 1.7, 0.5, Color(0.62, 0.62, 0.46))
	done({"grey": rocky(["4c5838", "5e6842", "727850"], ["33383a", "474c4a", "5e625a"]), "canvas": paint(12, "8a7450"), "canvas2": paint(12, "77643f"), "ochre": paint(12, "b8862c")})
	horde(190, func(x, z): return home.call(x, z) < 12.4 or steep(x, z), 11.0, 27.0, C)
	for q in [["furetto_mascherato_1", 1.4, -6.4], ["talpa_geode_1", 5.9, -7.0], ["medusa_ciclope_1", 5.2, -3.6]]:
		var p := on(q[1], q[2]); puff(p + Vector3.UP * 0.07, Vector2(2.3, 2.3), Color(1, 1, 1, 0.22), 0, Basis(Vector3.RIGHT, -PI / 2)); card(load("res://art/sprites/%s.png" % q[0]), 1.25, p, q[1] < 3.6)
	light(Vector3(-8, 9, 4), "dcc8c0", 0.50, "6c7c98", 0.60, "4c4a50", 0.005); sky("b07858", "6c5c68", "344258", "c09070")

func go() -> void:
	var args := OS.get_cmdline_user_args(); OUT = args[0]; DIR = HERE.path_join("../../hub/sorgenti/").simplify_path() + "/"; paint_foes()
	root.size = SIZE; root.msaa_3d = Viewport.MSAA_4X; root.positional_shadow_atlas_size = 4096; RenderingServer.directional_shadow_atlas_set_size(4096, true)
	root.add_child((load("res://scenes/hd2d_filter.tscn") as PackedScene).instantiate())
	for n in args[1].split(","):
		await begin(); cards.clear(); marks.clear(); plants.clear(); land = {}; rng.seed = hash(n); nz.seed = 11; nz.frequency = 0.02; night = false; far_tone = "5c4a3c"; cam.position = Vector3(0, 13, 13); call(n)
		var shots := [["", Vector3(2.0, 5.6, 5.2), Vector3(1.6, -2.7, -17), 54.0]] if n == "strada" else [["", Vector3(3.4, 13.6, 8.3), Vector3(3.4, 0.5, -5.2), 40.0], ["_vista", Vector3(1.0, 7.6, 12.5), Vector3(3.6, 1.0, -8.0), 40.0]]
		tamer(on(H.x, H.y) if n == "strada" else on(2.0, -4.2), Vector2(-0.1, -1) if n == "strada" else Vector2(0.6, -0.8), [Color(0.30, 0.31, 0.32), Color(0.62, 0.62, 0.60), Color(1.0, 0.94, 0.80), Color(1.0, 0.85, 0.6), 1.0], &"idle", Color(1.0, 0.68, 0.30, 0.35))
		for w in shots:
			aim(w[1], w[2], w[3]); var way: Vector3 = w[1] - w[2]; var t := atan2(way.y, Vector2(way.x, way.z).length())
			for c in cards:
				c.basis = Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.RIGHT, -t)
			for m in marks:
				print("falò ", cam.unproject_position(m))
			await shot(n + w[0], 18 if w[0] == "" else 4)
	quit()
