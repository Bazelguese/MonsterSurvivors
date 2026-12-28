extends "mappe.gd"
# Bozza usa e getta: brughiera e canyon nella stessa mappa. Tre modi, visti dove i due ambienti si toccano.
# Si lancia come mappe.gd; nomi: fianco, orlo, fondo, forra.
const MOOR := {"soil": "242c26", "low": "33402e", "high": "59633c", "path": "62583f", "stone": "7a4430",
	"soil2": "44302a", "low2": "5a4034", "high2": "7c5844", "path2": "8f7054", "band1": "54342a", "band2": "7a4a36", "band3": "a27050", "deep": "14363e", "shallow": "2a6068", "foam": "9cc4b8"}
var dry := func(_x: float, _z: float) -> float: return 0.0

func land_of(p: Dictionary, high: Callable, mask: Callable) -> void: # come terra(), con quanto è canyon in ogni punto
	dry = mask; land = MOOR.duplicate(); land.merge(p, true); var here: float = high.call(H.x, H.y)
	up = func(x: float, z: float) -> float: return lerpf(here, high.call(x, z), smoothstep(2.6, 5.5, Vector2(x, z).distance_to(H)))
	var n := 320; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var tall := PackedFloat32Array(); tall.resize((n + 1) * (n + 1))
	for j in n + 1:
		for i in n + 1:
			tall[j * (n + 1) + i] = up.call(i * 0.5 - 80.0, j * 0.5 - 125.0)
	for j in n + 1:
		for i in n + 1:
			var g := func(a: int, b: int) -> float: return maxf(tall[clampi(b, 0, n) * (n + 1) + clampi(a, 0, n)], land.get("sea", -99.0))
			var x := i * 0.5 - 80.0; var z := j * 0.5 - 125.0
			st.set_normal(Vector3(g.call(i - 1, j) - g.call(i + 1, j), 2.0, g.call(i, j - 1) - g.call(i, j + 1)).normalized()); st.set_uv(Vector2(tall[j * (n + 1) + i], mask.call(x, z))); st.add_vertex(Vector3(x, g.call(i, j), z))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			for q in [a, a + 1, a + n + 2, a, a + n + 2, a + n + 1]:
				st.add_index(q)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = own_mat("suolo2", land); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED; world.add_child(m)
# Quanto si è scesi, a gradoni, a s passi dall'orlo; lungo il sentiero invece si scende piano.
func steps(s: float, ramp: float) -> float:
	var h := smoothstep(0.0, 1.7, s) * 3.0 + smoothstep(5.0, 6.7, s) * 3.0 + smoothstep(10.5, 12.2, s) * 3.0
	return lerpf(clampf(s / 19.0, 0, 1) * 9.0, h, smoothstep(2.0, 3.6, ramp))
func steep(x: float, z: float) -> bool: return absf(up.call(x + 0.7, z) - up.call(x - 0.7, z)) + absf(up.call(x, z + 0.7) - up.call(x, z - 0.7)) > 0.9
func grow(area: Rect2) -> void:
	var wet := func(x: float, z: float) -> bool: return dry.call(x, z) > 0.42 or steep(x, z)
	var green := func(x: float, z: float) -> bool: return dry.call(x, z) < 0.62 or steep(x, z)
	sow("gr", [0, 1, 4], 5200, Vector2(0.8, 1.6), wet, -0.10, area); sow("gr", [5], 240, Vector2(1.0, 1.7), wet, -1.0, area); sprouts("gr", "39452f", "8b9160", "b0a070")
	sow("gorse", [2, 3], 620, Vector2(0.9, 1.6), wet, 0.08, area); sprouts("gorse", "3a4230", "6c7048", "d8b03c")
	sow("sand", [4, 1], 900, Vector2(0.5, 1.0), green, 0.02, area); sprouts("sand", "5c4a30", "a88a54")
	sow("dead", [7], 46, Vector2(1.8, 3.2), func(x, z): return green.call(x, z) or Vector2(x, z).distance_to(H) < 5, -1.0, area); sprouts("dead", "3a2a24", "745444")
func stones(at: Vector2, r: float, count := 8) -> void: # il cerchio di pietre
	for k in count:
		var a := TAU * k / count + 0.2
		rock("grey", on(at.x + cos(a) * r, at.y + sin(a) * r, -0.2), Vector3(0.62, 2.5 + 0.7 * sin(k * 2.3), 0.45), k + 3)
func spire(x: float, z: float, s: float, k: int) -> void: # una guglia a strati
	var o := on(x, z, -0.3); var h := 0.0
	for q in 4:
		var w: float = s * [1.25, 0.95, 1.12, 0.7][q]; rock("red", o + Vector3(0.14 * sin(q * 2.0 + k), h, 0), Vector3(w, s * 1.5, w * 0.9), k * 4 + q); h += s * 1.12
func scatter(count: int, area: Rect2) -> void:
	for k in count:
		var x := rng.randf_range(area.position.x, area.end.x); var z := rng.randf_range(area.position.y, area.end.y)
		if Vector2(x, z).distance_to(H) > 6 and road_gap(x, z) > 2 and up.call(x, z) > land.get("sea", -99.0):
			rock("red" if dry.call(x, z) > 0.5 else "grey", on(x, z, -0.15), Vector3(1.1, 0.85, 1) * rng.randf_range(0.25, 1.0), k)
func close(names: Array, places: Array, skip: Callable) -> void:
	done({"grey": rocky(["4c5838", "5e6842", "727850"], ["33383a", "474c4a", "5e625a"]), "red": rocky(["7c5844", "90684e", "a67e5c"], ["54342a", "7a4a36", "9a6448"], {"edge": 0.7})})
	horde(165, func(x, z): return skip.call(x, z) or steep(x, z) or up.call(x, z) < land.get("sea", -99.0) - 0.25); squad(names, places)
	light(Vector3(-8, 10, 4), "ffe0bc", 0.78, "7c8a96", 0.62, "6e6258", 0.004); sky("c89468", "8c7468", "4a5c68", "d8b088")
	for m in world.get_children(): # il fondo lontano sta sotto a tutto
		if m is MeshInstance3D and m.mesh is PlaneMesh:
			m.position.y = -11.5

func fianco() -> void: # due terre affiancate: l'erba finisce e comincia la terra rossa
	var line := func(x: float, z: float) -> float: return x * 0.8 + z * 0.35 - 1.5 + n2(x, z, 3) * 9
	land_of({"roads": roads([[-30, 4, -1, 0], [-1, 0, 9, -9], [9, -9, 12, -50], [-1, 0, -12, -16]])}, func(x: float, z: float) -> float: return n2(x, z, 5) * 1.1 + smoothstep(24, 44, line.call(x, z)) * 9.0 * (0.8 + n2(x, z, 4)), func(x: float, z: float) -> float: return clampf(0.5 + line.call(x, z) * 0.11, 0, 1))
	stones(Vector2(-9, -13), 4.6); stones(Vector2(-20, -34), 6.5); spire(11.5, -12.5, 1.15, 1); spire(15, -9, 0.8, 2); spire(17, -20, 1.7, 3); spire(24, -30, 2.2, 5); spire(10, -36, 2.0, 7)
	var area := Rect2(-34, -58, 68, 68); grow(area); scatter(34, area); flags(Vector2(11, -12), 9.5)
	close(["furetto_mascherato_1", "medusa_ciclope_1", "talpa_geode_1"], [[-3.4, 0.2], [3.4, -0.8], [2.4, 4.6]], func(x, z): return Vector2(x - 11.5, z + 12.5).length() < 2.2)
func cleft(x: float, z: float) -> Vector2: # la spaccatura: quanto si è dentro l'orlo, e quanto dista dalla discesa
	var near := -(z + 8.5) + n2(x, 0, 3) * 7 + n2(x, z, 9) * 1.4; var far := z + 62 + n2(x + 40, 0, 3) * 9; return Vector2(minf(near, far), absf(x - 5.5 - (z + 8) * -0.12))
func orlo() -> void: # sulla brughiera, davanti al canyon
	var river := func(x: float, z: float) -> float: return absf(z + 35 - sin(x * 0.13) * 4)
	land_of({"sea": -9.4, "roads": roads([[-30, 3, -1, -1], [-1, -1, 5.5, -7], [5.5, -7, 8.5, -29], [8.5, -29, 7, -46], [-1, -1, 30, 2]])}, func(x: float, z: float) -> float: var c := cleft(x, z); return -steps(c.x, c.y) + n2(x, z, 6) * 0.5 - 1.2 * smoothstep(3.2, 1.6, river.call(x, z)) * smoothstep(14, 18, c.x), func(x: float, z: float) -> float: return smoothstep(-1.6, 1.4, cleft(x, z).x) * (0.72 if cleft(x, z).x < 5.5 else 1.0))
	spire(-9, -30, 2.0, 1); spire(-15, -34, 1.6, 2); spire(18, -31, 1.8, 3); spire(24, -44, 2.2, 6); stones(Vector2(-12, -4), 3.6, 7); tree("gnarled", on(15, -4.5), 1.5, 0.5, Color(0.62, 0.62, 0.46))
	var area := Rect2(-36, -84, 72, 92); grow(area); scatter(40, area); flags(Vector2(8, -29), 7)
	close(["furetto_mascherato_1", "medusa_ciclope_1", "talpa_geode_1"], [[-3.6, 0.6], [3.4, 0.8], [2.0, 4.8]], func(x, z): return z < -40 or cleft(x, z).x > -0.6 and cleft(x, z).x < 12.8 and cleft(x, z).y > 1.8)
func fondo() -> void: # in fondo al canyon: la brughiera è lassù
	var s := func(x: float, z: float) -> float: return z + 27 + n2(x, 0, 3) * 7 + n2(x, z, 9) * 1.4 # passi dall'orlo, scendendo verso chi guarda
	var river := func(x: float, z: float) -> float: return absf(z - 3.5 - sin(x * 0.16) * 2.5 - x * 0.2)
	land_of({"sea": -0.4, "roads": roads([[-30, -3, -1, -2], [-1, -2, 7, -8], [7, -8, 9, -30], [-1, -2, 3, 12]])}, func(x: float, z: float) -> float: var c: float = s.call(x, z); return 9.0 - steps(c, absf(x - 7 + (z + 8) * 0.09)) + n2(x, z, 6) * 0.5 - 1.3 * smoothstep(2.6, 1.2, river.call(x, z)) * smoothstep(1.0, 3.0, absf(x - 1.5)), func(x: float, z: float) -> float: var c: float = s.call(x, z); return smoothstep(-1.6, 1.4, c) * (0.70 if c < 5.5 else 1.0))
	spire(-9, -9, 1.3, 1); spire(-13, -6.5, 0.9, 2); spire(17, -7, 1.4, 3); stones(Vector2(-10, -34), 4.5); tree("gnarled", on(1, -30), 1.7, 0.5, Color(0.62, 0.62, 0.46)); tree("gnarled", on(20, -31), 1.9, 2.5, Color(0.62, 0.62, 0.46))
	var area := Rect2(-36, -58, 72, 68); grow(area); scatter(34, area); flags(Vector2(-3, -5), 9)
	close(["furetto_mascherato_1", "medusa_ciclope_1", "talpa_geode_1"], [[-3.6, 0.2], [3.4, -0.2], [2.2, 4.4]], func(x, z): return Vector2(x + 9, z + 9).length() < 2.4 or river.call(x, z) < 2.4 or s.call(x, z) > -0.6 and s.call(x, z) < 12.8 and absf(x - 7 + (z + 8) * 0.09) > 1.8)
func forra() -> void: # la brughiera di oggi, con una forra: un luogo da conquistare
	var s := func(x: float, z: float) -> float: return (1.0 - Vector2((x - 5) / 15.0, (z + 19) / 11.5).length()) * 12.5 + n2(x, z, 5) * 3
	land_of({"roads": roads([[-30, 3, -1, -1], [-1, -1, 4, -8], [4, -8, 5, -18], [-1, -1, 30, 0]])}, func(x: float, z: float) -> float: var c: float = s.call(x, z); return -lerpf(clampf(c / 9.0, 0, 1) * 4.0, smoothstep(0.0, 1.9, c) * 4.0, smoothstep(2.0, 3.6, absf(x - 3.5) if z > -19 else 9.0)) + n2(x, z, 5) * 0.8 * smoothstep(1.0, -3.0, c), func(x: float, z: float) -> float: return smoothstep(-1.2, 1.2, s.call(x, z)))
	spire(9, -19, 1.2, 1); spire(-2, -20, 1.0, 2); spire(13, -21, 0.9, 4); stones(Vector2(-18, -36), 6.0); tree("gnarled", on(17, -8), 1.6, 0.5, Color(0.62, 0.62, 0.46))
	var area := Rect2(-36, -60, 72, 70); grow(area); scatter(26, area); flags(Vector2(5, -19), 15.5, 13)
	close(["furetto_mascherato_1", "medusa_ciclope_1", "talpa_geode_1"], [[-3.6, 0.4], [3.4, 0.4], [2.2, 4.6]], func(_x, _z): return false)

func go() -> void:
	var args := OS.get_cmdline_user_args(); OUT = args[0]; DIR = HERE.path_join("../../hub/sorgenti/").simplify_path() + "/"; paint_foes()
	root.size = SIZE; root.msaa_3d = Viewport.MSAA_4X; root.positional_shadow_atlas_size = 4096; RenderingServer.directional_shadow_atlas_set_size(4096, true)
	root.add_child((load("res://scenes/hd2d_filter.tscn") as PackedScene).instantiate())
	for n in args[1].split(","):
		await begin(); cards.clear(); plants.clear(); land = {}; rng.seed = hash(n); nz.seed = 11; nz.frequency = 0.02; night = false; far_tone = "5c4a3c"; cam.position = Vector3(0, 13, 13); call(n)
		tamer(on(H.x, H.y), Vector2(0.1, -1), [Color(0.30, 0.31, 0.32), Color(0.62, 0.62, 0.60), Color(1.0, 0.94, 0.80), Color(1.0, 0.85, 0.6), 1.0], &"walk", Color(1.0, 0.68, 0.30, 0.55))
		var o := up.call(H.x, H.y) as float
		for w in [["", 45.0, 18.5, Vector3(H.x + 1.0, o + 0.6, H.y - 2.2)], ["_vista", 24.0, 27.0, Vector3(H.x + 1.5, o + (2.6 if n == "fondo" else 0.6), H.y - 8)]]:
			var t := deg_to_rad(w[1]); var at: Vector3 = w[3]; aim(at + Vector3(0, sin(t), cos(t)) * w[2], at, 40.0)
			for c in cards:
				c.basis = Basis(Vector3.RIGHT, -t)
			await shot(n + w[0], 18 if w[0] == "" else 4)
	quit()
