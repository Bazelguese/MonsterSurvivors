extends "viaggio.gd"
# Bozza usa e getta: due brughiere divise da una gola, e il passo in fondo al canyon. Si lancia come mappe.gd; nomi: gola, passo.
func gola() -> void: # dalla prima brughiera si vede la seconda, ma in mezzo c'è il vuoto
	var inside := func(x: float, z: float) -> float: return minf(-(z + 8.6) + n2(x, 0, 3) * 6 + n2(x, z, 9) * 1.2, z + 31.5 + n2(x + 40, 0, 3) * 7)
	land_of({"sea": -11.2, "far_z": -26.0, "far_tint": Vector3(1.45, 1.10, 0.80), "roads": roads([[-30, 5, -2, 0], [-2, 0, 30, 3], [-40, -44, 6, -40], [6, -40, 9, -90]])}, func(x: float, z: float) -> float: var s: float = inside.call(x, z); return -(smoothstep(0, 1.2, s) * 4.0 + smoothstep(1.8, 2.9, s) * 3.6 + smoothstep(3.5, 4.5, s) * 3.2 + smoothstep(6.0, 7.5, s) * 1.4) + n2(x, z, 6) * 0.6 * smoothstep(1, -3, s), func(x: float, z: float) -> float: return smoothstep(-1.3, 0.9, inside.call(x, z)))
	stones(Vector2(-13, -3), 3.4, 7); tree("gnarled", on(14.5, -3.5), 1.5, 0.5, Color(0.62, 0.62, 0.46)); tree("gnarled", on(-9, -40), 1.8, 2.0, Color(0.70, 0.60, 0.40)); tree("umbrella", on(22, -44), 1.9, 1.0, Color(0.70, 0.62, 0.40))
	grow(Rect2(-36, -28, 72, 36)); var bare := func(x: float, z: float) -> bool: return inside.call(x, z) > -0.6
	sow("gr", [0, 1, 4], 3600, Vector2(0.8, 1.6), bare, -0.10, Rect2(-46, -92, 92, 62)); sprouts("gr", "5a4a2c", "b89a58", "c8b070"); sow("gorse", [2, 3], 500, Vector2(0.9, 1.6), bare, 0.08, Rect2(-46, -92, 92, 62)); sprouts("gorse", "4c3c28", "8a6c40", "c86a3c"); scatter(30, Rect2(-34, -9, 68, 18)); scatter(20, Rect2(-34, -80, 68, 44))
	flags(Vector2(2, -42), 9, 9)
	close(["furetto_mascherato_1", "medusa_ciclope_1", "talpa_geode_1"], [[-3.4, 0.8], [3.4, 0.9], [2.0, 4.6]], func(x, z): return inside.call(x, z) > -0.8)
	for k in 90: # l'orda dell'altra parte
		var x := rng.randf_range(-32, 34); var z := rng.randf_range(-62, -35)
		if inside.call(x, z) < -1.5:
			card(foes[rng.randi() % foes.size()], rng.randf_range(1.0, 1.45), on(x, z), rng.randf() < 0.5)
func passo() -> void: # l'unico punto da cui si passa: un guado fra due guglie, in fondo al canyon
	var river := func(x: float, z: float) -> float: return absf(x - 7.0 - sin(z * 0.17 + 1.0) * 2.6)
	var rim := func(x: float, z: float) -> float: return minf(minf(x + 33 + n2(0, z, 4) * 6, 42 - x + n2(9, z, 4) * 6), z + 56 + n2(x, 0, 4) * 6)
	var ramp := func(x: float, z: float) -> float: return absf(z + 3.5) if x < 0 else absf(z + 9.0)
	land_of({"sea": -0.4, "roads": roads([[-40, -3.5, -2, -3.5], [-2, -3.5, 7, -8], [7, -8, 16, -9], [16, -9, 48, -9]])}, func(x: float, z: float) -> float:
		var ford := smoothstep(1.6, 3.6, absf(z + 7.6)); return 9.0 - steps(rim.call(x, z), ramp.call(x, z)) + n2(x, z, 6) * 0.5 * smoothstep(3, 6, river.call(x, z)) - smoothstep(3.6, 1.9, river.call(x, z)) * lerpf(0.62, 1.9, ford), func(x: float, z: float) -> float: var c: float = rim.call(x, z); return smoothstep(-1.6, 1.4, c) * (0.70 if c < 5.5 else 1.0))
	spire(-0.8, -12.4, 1.4, 1); spire(12.0, -13.6, 1.7, 2); spire(13.6, -3.2, 1.0, 4); spire(-10, -15, 1.3, 5); spire(18, -24, 2.0, 6); spire(-6, -28, 1.8, 7)
	for k in 7: # i sassi del guado
		rock("red", Vector3(4.2 + k * 1.05, -0.55, -7.9 + 0.5 * sin(k * 2.1)), Vector3(0.62, 0.42, 0.52), k)
	var area := Rect2(-46, -66, 94, 76); grow(area); scatter(40, area); flags(Vector2(8, -8), 8.6, 10)
	close(["furetto_mascherato_1", "medusa_ciclope_1", "talpa_geode_1"], [[-3.4, 0.6], [2.6, 2.8], [-1.0, 4.8]], func(x, z): return river.call(x, z) < 3.4 and absf(z + 7.6) > 1.8 or rim.call(x, z) > -0.6 and rim.call(x, z) < 12.8 and ramp.call(x, z) > 1.8)

func go() -> void:
	var args := OS.get_cmdline_user_args(); OUT = args[0]; DIR = HERE.path_join("../../hub/sorgenti/").simplify_path() + "/"; paint_foes()
	root.size = SIZE; root.msaa_3d = Viewport.MSAA_4X; root.positional_shadow_atlas_size = 4096; RenderingServer.directional_shadow_atlas_set_size(4096, true)
	root.add_child((load("res://scenes/hd2d_filter.tscn") as PackedScene).instantiate())
	for n in args[1].split(","):
		await begin(); cards.clear(); plants.clear(); land = {}; rng.seed = hash(n); nz.seed = 11; nz.frequency = 0.02; night = false; far_tone = "5c4a3c"; cam.position = Vector3(0, 13, 13); call(n)
		for m in world.get_children():
			if m is MeshInstance3D and m.mesh is PlaneMesh: m.position.y = -18.0
		tamer(on(H.x, H.y), Vector2(0.1, -1), [Color(0.30, 0.31, 0.32), Color(0.62, 0.62, 0.60), Color(1.0, 0.94, 0.80), Color(1.0, 0.85, 0.6), 1.0], &"walk", Color(1.0, 0.68, 0.30, 0.55))
		var o := up.call(H.x, H.y) as float; var gap := n == "gola"
		for w in [["", 37.0 if gap else 45.0, 18.5, Vector3(H.x + 1.5, o + 0.6, H.y - (5.2 if gap else 3.0))], ["_vista", 31.0 if gap else 24.0, 31.0 if gap else 29.0, Vector3(H.x + 2.5, o + (-1.0 if gap else 1.6), H.y - (12.4 if gap else 9))]]:
			var t := deg_to_rad(w[1]); var at: Vector3 = w[3]; aim(at + Vector3(0, sin(t), cos(t)) * w[2], at, 40.0)
			for c in cards:
				c.basis = Basis(Vector3.RIGHT, -t)
			await shot(n + w[0], 18 if w[0] == "" else 4)
	quit()
