extends "plastico.gd"
# Bozza usa e getta: la mappa incontaminata, irregolare, divisa in regioni. Un'unità qui sono dieci del gioco. Si lancia come plastico.gd.
# Scrive regioni.png, regioni_id.png (che regione è ogni punto), regioni.json (dove cadono i nomi) e veduta.png.
const COAST := [[-116, -64], [-98, -88], [-52, -97], [0, -99], [50, -96], [94, -90], [122, -66], [113, -36], [125, -8], [106, 14], [117, 42], [94, 60], [78, 51], [58, 72], [36, 88], [20, 78], [9, 66], [0, 80], [-24, 91], [-50, 80], [-66, 90], [-93, 71], [-88, 48], [-117, 34], [-122, 2], [-107, -20], [-121, -42]]
# nome, centro, quale terra (0 prima brughiera, 1 canyon, 2 seconda), dove sta il falò
const LANDS := [["Costa dei fiori", -56, 63, 0, -54, 66], ["Conca del lago", -88, 24, 0, -66, 30], ["Bosco vecchio", -32, 12, 0, -40, -12], ["Torbiera", -84, -14, 0, -66, -14],
	["Canyon delle guglie", -76, -60, 1, -74, -54], ["Gran cascata", 0, -60, 1, -20, -58], ["Canyon dell'arco", 76, -60, 1, 56, -56],
	["Mare d'erba", 34, 4, 2, 48, -8], ["Terre del cratere", 90, -14, 2, 76, -10], ["Cresta di ferro", 88, 34, 2, 76, 32], ["Bosco rosso", 36, 60, 2, 44, 44]]
const GATES := [[0, 1, -74, 44], [0, 2, -46, 38], [1, 2, -59, 18], [1, 3, -86, 4], [2, 3, -58, 0], [3, 4, -80, -36], [4, 5, -38, -61], [5, 6, 38, -58], [6, 8, 80, -36], [8, 7, 62, -6], [8, 9, 88, 10], [9, 10, 62, 46], [7, 10, 38, 30]]
const TRACKS := [[[-54, 66], [-74, 44], [-66, 30], [-59, 18], [-40, -12], [-58, 0], [-66, -14], [-80, -36], [-74, -54], [-38, -61], [-20, -58], [3, -60], [38, -58], [56, -56], [80, -36], [76, -10], [62, -6], [48, -8], [38, 30], [44, 44], [62, 46], [76, 32], [88, 10], [76, -10]], [[-54, 66], [-46, 38], [-40, -12]], [[-66, 30], [-86, 4], [-66, -14]], [[76, 32], [100, 34]]]
const SIGHTS := [["Fonte calda", -106, 12, 0], ["Lago nero", -90, 28, 0], ["Albero padre", -22, 6, 0], ["Quercia folgorata", -98, -8, 0], ["Le guglie", -92, -66, 1], ["Ossario", -52, -68, 1], ["La cascata", 6, -84, 1], ["Grande arco", 84, -66, 1], ["Grotte", 50, -40, 1], ["Grande nido", 22, 10, 2], ["Cratere", 98, -20, 2], ["Dente nero", 106, 38, 2], ["L'isola", 5, 21, 3], ["Faraglioni", -76, 92, 0]]
const LAKES2 := [[-90, 28, 13.0, 9.0], [-104, 10, 3.6, 2.6], [-110, 15, 3.0, 2.2], [-102, 16, 2.4, 1.8], [-88, -20, 4.6, 3.0], [-78, -24, 4.0, 2.8], [-94, -14, 3.4, 2.2], [-82, -10, 3.0, 2.2], [-74, -17, 2.6, 2.0]]
var shorec := PackedFloat32Array()
func bake_coast() -> void: # quanto si è dentro la terra, su una griglia da 2
	shorec.resize(161 * 121); var pts := PackedVector2Array()
	for q in COAST: pts.append(Vector2(q[0], q[1]))
	for j in 121:
		for i in 161:
			var p := Vector2(i * 2 - 160, j * 2 - 120); var d := 999.0
			for k in pts.size(): d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[k], pts[(k + 1) % pts.size()])))
			shorec[j * 161 + i] = d if Geometry2D.is_point_in_polygon(p, pts) else -d
func inland(x: float, z: float) -> float:
	var u := clampf((x + 160) / 2, 0, 159.9); var v := clampf((z + 120) / 2, 0, 119.9); var i := int(u); var j := int(v); u -= i; v -= j
	return lerpf(lerpf(shorec[j * 161 + i], shorec[j * 161 + i + 1], u), lerpf(shorec[(j + 1) * 161 + i], shorec[(j + 1) * 161 + i + 1], u), v) + n2(x, z, 3.2) * 9 + n2(x, z, 9) * 2.5
func brim(x: float) -> float: return -29.0 - 7.0 * smoothstep(30, 100, absf(x)) + n2(x, 7, 3) * 12 # dove comincia il canyon
func region(x: float, z: float) -> Vector2: # la regione, e quanto è lontano il confine
	x += n2(z, x, 3) * 14; z += n2(x, z, 3) * 14; var side := 1 if z < brim(x) + 2.0 else (0 if x < rx(z) else 2); var best := 999.0; var next := 999.0; var who := 0
	for k in LANDS.size():
		if LANDS[k][3] != side: continue
		var d := Vector2(x - LANDS[k][1], z - LANDS[k][2]).length()
		if d < best: next = best; best = d; who = k
		elif d < next: next = d
	return Vector2(who, next - best)
func oak(o: Vector3, s: float, leaf: String) -> void: # un albero enorme
	pipe("bark", [o + Vector3.DOWN, o + Vector3(0.3, 3, 0) * s, o + Vector3(-0.2, 6, 0.2) * s], [2.2 * s, 1.3 * s, 0.9 * s], 8, 0.15)
	for k in 7: var a := k * 0.9; pipe("bark", [o + Vector3(cos(a), 0.6, sin(a)) * 1.2 * s, o + Vector3(cos(a) * 4.0, -0.3, sin(a) * 3.6) * s], [0.7 * s, 0.12 * s], 5)
	for k in 13: var a := k * 2.4; var r := sqrt(k) * 1.5; var c := o + Vector3(cos(a) * r, 7.2 - r * 0.36 + 0.5 * sin(k * 2.0), sin(a) * r) * s; rock(leaf, c, Vector3(2.5, 2.2, 2.4) * s, k)
func terre() -> void:
	bake_coast(); river(); var t0 := Time.get_ticks_msec()
	var gullies := [[[-3, 40], [-14, 45], [-28, 43]], [[13, 58], [24, 50]], [[4, 14], [14, 18]]]
	var gor := func(x: float, z: float) -> float:
		x += n2(z, x, 4) * 3.0; z += n2(x, z, 5) * 3.0; var w := 4.8 + 3.8 * smoothstep(9, 0, absf(z - 20)) + 3.0 * smoothstep(60, 74, z); var b := w - gorge(x, z)
		if absf(x) < 34:
			for g in gullies: b = maxf(b, 2.4 - path(g, x, z))
		return b + n2(x, z, 11) * 1.5
	var wide := func(x: float, z: float) -> float: return minf(brim(x) - z + n2(x, z, 5) * 6, inland(x, z) - 10.0 + n2(x, z, 6) * 5)
	var ramps := [[[-80, -28], [-78, -47]], [[81, -28], [76, -48]]]
	var ramp := func(x: float, z: float) -> float: return minf(path(ramps[0], x, z), path(ramps[1], x, z)) if absf(z + 38) < 16 else 99.0
	var isle := func(x: float, z: float) -> float: return Vector2(x - 5.0, z - 20.5).length()
	var rim := func(x: float, z: float) -> float: return maxf(gor.call(x, z), wide.call(x, z)) if isle.call(x, z) > 2.7 else -3.0
	var ponds := func(x: float, z: float) -> float:
		if x > -60 or z > 44 or z < -34: return -9.0
		var r := -9.0
		for l in LAKES2: r = maxf(r, (1.0 - Vector2((x - l[0]) / l[2], (z - l[1]) / l[3]).length()) * minf(l[2], l[3]) + n2(x, z, 9) * 1.2)
		return r
	var road := func(x: float, z: float) -> float:
		x += n2(z, x, 2.2) * 8.0; z += n2(x, z, 2.6) * 6.0; var b := 99.0
		for t in TRACKS: b = minf(b, path(t, x, z))
		return b
	var gate := func(x: float, z: float) -> float:
		var b := 99.0
		for g in GATES: b = minf(b, Vector2(x - g[2], z - g[3]).length())
		return b
	var mesas := [[-62, -78, 6.5], [-26, -74, 5.5], [24, -72, 6.5], [58, -76, 5.0], [-96, -52, 4.6], [98, -52, 5.0], [16, -46, 4.0], [-30, -46, 3.8]]
	var high := func(x: float, z: float) -> float:
		var k := inland(x, z)
		if k < -5.0: return -16.0
		var g: float = gor.call(x, z); var w: float = wide.call(x, z); if isle.call(x, z) <= 2.7: g = -3.0
		var c := maxf(g, w); var broad := w >= g; var reg := region(x, z); var pass_: float = minf(gate.call(x, z) - 4.0, (road.call(x, z) - 1.5) * 1.6); var ridge := smoothstep(5.5, 1.0, reg.y) * smoothstep(0, 4, pass_)
		var h := n2(x, z, 1.6) * 5.0 * smoothstep(0, -9, c) + n2(x, z, 6) * 0.5 + 0.6
		h += ridge * (3.4 + n2(x, z, 9) * 3.0) * smoothstep(0, 6, k) * smoothstep(0, -3, c) # i crinali fra una regione e l'altra
		h += hill(x, z, 106, 38, 17, 5.5) + hill(x, z, -22, 6, 10, 2.5) + hill(x, z, 22, 10, 8, 3.6) + hill(x, z, -104, 44, 12, 4) + hill(x, z, 60, 62, 9, 3)
		if z < brim(x) + 4.0: h += smoothstep(4, -10, z - brim(x)) * (7.0 + n2(x, z, 7) * 9.0) * smoothstep(-1, 5, k) * smoothstep(3.0, 8.0, ramp.call(x, z)) # le montagne che chiudono il canyon
		h += smoothstep(8, 2, path([[104, 6], [96, 20], [104, 28]], x, z)) * 4.0; var q := Vector2(x - 98, z + 20).length(); h += 3.0 * exp(-pow((q - 9) / 2.2, 2)) - smoothstep(8, 3, q) * 2.6
		h = lerpf(maxf(h, 0.0), 0.3, smoothstep(-1.5, 0.5, ponds.call(x, z))) - smoothstep(-0.6, 1.4, ponds.call(x, z)) * 1.6
		var down := (smoothstep(0, 1.4, c) * 3.0 + smoothstep(3.0, 4.4, c) * 2.6 + smoothstep(6.0, 7.4, c) * 2.4) if broad else smoothstep(0, 1.6, c) * 8.0
		if broad and c > 3.0:
			for m in mesas: var e: float = m[2] - Vector2(x - m[0], z - m[1]).length() + n2(x, z, 8) * 2.4; down = minf(down, 8.0 - 2.6 * smoothstep(0, 1.0, e) - 2.4 * smoothstep(2.0, 3.0, e))
			down = minf(down, 8.0 - smoothstep(0.15, 0.4, ridge * smoothstep(0, 5, gorge(x, z) - 4)) * 3.4 - smoothstep(0.55, 0.8, ridge) * 2.6)
		if broad: down = lerpf(clampf(c / 12.0, 0, 1) * 8.0, down, smoothstep(1.6, 3.2, ramp.call(x, z)))
		h = h * lerpf(smoothstep(1.0, -1.5, c), 1.0, 0.0) - down
		if isle.call(x, z) > 2.7: h -= smoothstep(2.2, 1.1, gorge(x, z)) * smoothstep(-1, 1, c) * (0.35 if Vector2(x - rx(-60), z + 60).length() < 2.4 else 1.0)
		return lerpf(h, -14.0, smoothstep(0.4, -1.8, k)) if k < 0.4 else h
	dry = func(x: float, z: float) -> float: return maxf(smoothstep(-0.9, 0.7, rim.call(x, z)), smoothstep(1.5, -1.0, inland(x, z)))
	var burnt := func(x: float, z: float) -> float: return maxf(smoothstep(16, 7, Vector2(x - 106, z - 38).length()), smoothstep(12, 7, Vector2(x - 98, z + 20).length()))
	land = MOOR.duplicate(); land.merge({"sea": -8.5, "far_tint": Vector3(1.55, 1.12, 0.74), "grid": 5.0, "cliff": 0.60, "road_wide": 0.0, "roads": roads([])}); up = high
	var sx := 0.5; var nx := 528; var nzz := 412; var x00 := -132.0; var z00 := -106.0; var tall := PackedFloat32Array(); tall.resize((nx + 1) * (nzz + 1)); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nzz + 1:
		for i in nx + 1: tall[j * (nx + 1) + i] = high.call(i * sx + x00, j * sx + z00)
	print("quote ", Time.get_ticks_msec() - t0)
	for j in nzz + 1:
		for i in nx + 1:
			var g := func(a: int, b: int) -> float: return maxf(tall[clampi(b, 0, nzz) * (nx + 1) + clampi(a, 0, nx)], -8.5)
			var x := i * sx + x00; var z := j * sx + z00; var t := tall[j * (nx + 1) + i]
			st.set_normal(Vector3(g.call(i - 1, j) - g.call(i + 1, j), 2 * sx, g.call(i, j - 1) - g.call(i, j + 1)).normalized())
			if t < -13.0: st.set_uv(Vector2(-16, 1)); st.set_color(Color(1, 26 / 32.0, 0)); st.set_uv2(Vector2())
			else: st.set_uv(Vector2(t, dry.call(x, z))); st.set_color(Color(clampf(road.call(x, z) / 2.0, 0, 1), region(x, z).x / 32.0, 0)); st.set_uv2(Vector2(1.0 if x > rx(z) else 0.0, burnt.call(x, z)))
			st.add_vertex(Vector3(x, g.call(i, j), z))
	for j in nzz:
		for i in nx:
			var a := j * (nx + 1) + i
			for q in [a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1]: st.add_index(q)
	var m := MeshInstance3D.new(); m.name = "terra"; m.mesh = st.commit(); m.material_override = own_mat("suolo2", land); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED; world.add_child(m); print("terra ", Time.get_ticks_msec() - t0)
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES) # il mare tutto attorno
	for q in [[-900, -900], [900, -900], [900, 900], [-900, -900], [900, 900], [-900, 900]]: st.set_normal(Vector3.UP); st.set_uv(Vector2(-16, 1)); st.set_uv2(Vector2()); st.set_color(Color(1, 26 / 32.0, 0)); st.add_vertex(Vector3(q[0], -8.9, q[1]))
	var ocean := MeshInstance3D.new(); ocean.name = "mare"; ocean.mesh = st.commit(); ocean.material_override = m.material_override; ocean.cast_shadow = 0; world.add_child(ocean)
	for k in LAKES2.size():
		var l: Array = LAKES2[k]; var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(l[2], l[3]) * 3.4; w.mesh = pm; w.position = Vector3(l[0], -0.35, l[1]); w.cast_shadow = 0; w.material_override = paint(12, "123a44" if k == 0 else ("1c6468" if k < 4 else "2c3a2c")); world.add_child(w)
	var side := func(x: float, z: float) -> int: return region(x, z).x as int
	var no := func(x: float, z: float) -> bool: return rim.call(x, z) > -1.2 or ponds.call(x, z) > -0.8 or road.call(x, z) < 1.4 or inland(x, z) < 1.5
	var one := func(x: float, z: float) -> bool: return no.call(x, z) or x > rx(z) or z < brim(x) - 6
	var two := func(x: float, z: float) -> bool: return no.call(x, z) or x < rx(z) or burnt.call(x, z) > 0.4 or z < brim(x) - 6
	var west := Rect2(-124, -46, 138, 140); var east := Rect2(-6, -46, 132, 138)
	sow("a", [0, 1, 4], 6000, Vector2(0.9, 1.7), one, -0.12, west); sprouts("a", "3c4a32", "8a9460"); sow("b", [2, 3], 1500, Vector2(1.0, 1.7), one, 0.04, west); sprouts("b", "3a4230", "6c7048", "d8b03c")
	sow("c", [0, 1, 4], 6000, Vector2(0.9, 1.7), two, -0.10, east); sprouts("c", "6a5630", "c8a662"); sow("d", [2, 3], 1200, Vector2(1.0, 1.7), two, 0.06, east); sprouts("d", "4c3c28", "8a6c40", "c8683c")
	sow("f", [2, 3], 2600, Vector2(1.2, 2.0), func(x, z): return one.call(x, z) or side.call(x, z) != 0, -0.25, Rect2(-96, 34, 100, 58)); sprouts("f", "3a4a34", "6c7850", "e0c04a") # la costa dei fiori
	sow("g", [0, 1], 6500, Vector2(1.7, 2.7), func(x, z): return two.call(x, z) or side.call(x, z) != 7, -0.4, Rect2(4, -34, 66, 72)); sprouts("g", "6e5628", "b8923c") # il mare d'erba
	sow("e", [0, 1], 700, Vector2(1.6, 2.6), func(x, z): return ponds.call(x, z) < -2.6 or ponds.call(x, z) > -0.4 or inland(x, z) < 2, -1.0, Rect2(-120, -32, 60, 76)); sprouts("e", "4f5c30", "93984e")
	print("erba ", Time.get_ticks_msec() - t0)
	for k in 2200:
		var x := rng.randf_range(-120, 124); var z := rng.randf_range(-44, 90)
		if no.call(x, z) or z < brim(x) - 2: continue
		var r: int = side.call(x, z); var much: float = {2: 0.85, 10: 0.85, 7: 0.02, 0: 0.12, 3: 0.12}.get(r, 0.20)
		if rng.randf() > much or burnt.call(x, z) > 0.2 or Vector2(x - LANDS[r][4], z - LANDS[r][5]).length() < 4 or Vector2(x + 22, z - 6).length() < 7: continue
		tree(["bushy", "round", "gnarled", "umbrella"][k % 4], on(x, z, -0.1), rng.randf_range(0.8, 1.35), k, Color(0.40, 0.56, 0.34) if r == 2 else (Color(0.95, 0.38, 0.22) if r == 10 else (Color(0.50, 0.62, 0.38) if r < 4 else Color(0.82, 0.62, 0.36))))
	oak(on(-22, 6, -0.3), 1.5, "leaf"); tree("gnarled", on(-98, -8, -0.2), 3.0, 1.0, Color(0.42, 0.40, 0.34))
	for k in 7: mangrove(on([-88, -80, -92, -76, -84, -96, -72][k], [-24, -19, -11, -27, -15, -21, -21][k], -0.8), 0.32, k)
	for k in 22: var a := k * 2.4; var r := sqrt(k) * 2.9; spire(-92 + cos(a) * r, -66 + sin(a) * r * 0.75, 0.9 + 0.6 * absf(sin(k * 1.9)), k)
	bones(on(-52, -68), 0.12, 1.35); arch(on(84, -66, -0.3), 0.35, 2.3)
	for q in [[2.6, 4.6, -3.0, -88.5, -86.4], [3.0, -3.0, -8.2, -86.4, -84.0]]:
		for i in 6: var x0: float = 6.0 - q[0] + i * q[0] / 3; var x1: float = x0 + q[0] / 3 * 0.96; quad("foam" if i % 2 else "fall", Vector3(x0, q[1], q[3]), Vector3(x1, q[1], q[3]), Vector3(x1, q[2], q[4]), Vector3(x0, q[2], q[4]))
	for k in 5: var c := Vector3(44 + k * 3.0, -6.4, brim(44 + k * 3.0) - 7.5); rock("red", c + Vector3(0, -1.6, -0.8), Vector3(2.4, 4.0, 2.0), k + 40); box("dark", c + Vector3(0, -0.6, 1.0), Vector3(1.3, 1.9, 0.7))
	rock("ore", on(98, -20, -0.8), Vector3(3.2, 4.6, 3.0), 4); omni(on(98, -20) + Vector3(0, 3, 4), Color("8fd8f0"), 4.0, 12.0)
	for k in 9: var a := k * 0.7; shard("vein", on(98, -20) + Vector3(cos(a) * 2.6, 0.5, sin(a) * 2.4), on(98, -20) + Vector3(cos(a) * 3.4, 2.4, sin(a) * 3.1), 0.22)
	for k in 24: var w := k / 23.0; var c := Vector2(104, 6).lerp(Vector2(96, 20), w * 2) if w < 0.5 else Vector2(96, 20).lerp(Vector2(104, 28), w * 2 - 1); var o := on(c.x + sin(k * 3.0) * 1.4, c.y, -0.4); shard("ore", o, o + Vector3(1.4 + sin(k), 3.0 + 2.4 * absf(sin(k * 2.3)), -0.8), 0.7)
	var tooth := on(106, 38, -1.0) # il Dente nero: pietra, non un castello
	for k in 15: var a := k * 2.4; var r := sqrt(k) * 1.7; var b := tooth + Vector3(cos(a) * r, 0, sin(a) * r * 0.8); shard("black", b, b + Vector3(-1.2 + cos(a) * r * 0.25, 19.0 - r * 2.3 + sin(k * 1.7) * 1.4, sin(a) * r * 0.2), 2.6 - r * 0.22)
	var nest := on(22, 10, 0.2)
	for k in 46: var a := k * 0.55; var r := 3.4 + 0.5 * sin(k * 2.0); pipe("bark", [nest + Vector3(cos(a) * r, 0.3 + 0.35 * (k % 4), sin(a) * r), nest + Vector3(cos(a + 0.9) * r, 0.6 + 0.35 * (k % 4), sin(a + 0.9) * r)], [0.22, 0.10], 4)
	for k in 3: rock("bone", nest + Vector3(cos(k * 2.1) * 1.3, 0.2, sin(k * 2.1) * 1.2), Vector3(0.9, 1.7, 0.9), k)
	tree("gnarled", on(5.0, 20.5), 1.1, 1.0, Color(0.98, 0.62, 0.74))
	for k in 16: # i faraglioni in mare
		var p := Vector2([-76, -82, -70, -40, -30, -128, -126, 128, 122, 126, 88, 70, 48, -110, 26, 8][k], [92, 95, 97, 90, 97, 16, -8, 12, 26, 60, 72, 74, 96, 56, 92, 92][k]); if inland(p.x, p.y) < -2: spire(p.x, p.y, 1.1 + 0.6 * absf(sin(k * 2.1)), k)
	for l in LANDS:
		var o := on(l[4], l[5]); blaze(o, 0.9, 2.0, 7.0)
		for k in 8: var a := TAU * k / 8; rock("grey", o + Vector3(cos(a) * 1.5, 0, sin(a) * 1.4), Vector3(0.4, 0.5, 0.4), k)
	done({"rock": rocky(["8a624a", "9c7054", "b28462"], ["5a382c", "84503a", "a8704e"], {"edge": 0.7}), "grey": rocky(["5a6448", "6c7650", "808860"], ["42484a", "565c5c", "70746a"]), "red": rocky(["8a624a", "9c7054", "b28462"], ["5a382c", "84503a", "a8704e"], {"edge": 0.7}), "leaf": rocky(["2c4426", "36522a", "486230"], ["18261a", "223420", "2e4426"], {"edge": 0.5}), "black": rocky(["2c2630", "38303c", "443a48"], ["17131b", "231d28", "302836"]), "ore": rocky(["4a5660", "5c6a74", "74828a"], ["262c34", "3a444e", "56646e"], {"edge": 0.55}), "vein": paint(8, "8fe0ff", 1.6), "foam": paint(8, "8fb4b0"), "fall": paint(8, "46807f"), "canvas": paint(12, "a08a62"), "canvas2": paint(12, "8a744c")})
	light(Vector3(-9, 9, 5), "ffe6c4", 1.25, "8c9cac", 0.85, "3a322e", 0.0)
	for q in world.get_children():
		if q is DirectionalLight3D: q.directional_shadow_max_distance = 520; q.shadow_bias = 0.08
		if q is MeshInstance3D and q.mesh is PlaneMesh and q.mesh.size.x > 1000: q.visible = false
	print("tutto ", Time.get_ticks_msec() - t0)

func go() -> void:
	var args := OS.get_cmdline_user_args(); OUT = args[0]; DIR = HERE.path_join("../../hub/sorgenti/").simplify_path() + "/"; root.size = Vector2i(2880, 1620)
	root.msaa_3d = Viewport.MSAA_4X; RenderingServer.directional_shadow_atlas_set_size(8192, true)
	await begin(); rng.seed = 5; nz.seed = 11; nz.frequency = 0.02; night = false; cam.far = 1500; terre()
	var t := deg_to_rad(57); aim(Vector3(0, -3, -1) + Vector3(0, sin(t), cos(t)) * 440, Vector3(0, -5, -1), 25.6); await shot("regioni", 4)
	var out := {}; var put := func(n: String, x: float, z: float, k: int) -> void: var p := cam.unproject_position(on(x, z)); out[n] = [p.x, p.y, k]
	for s in SIGHTS: put.call(s[0], s[1], s[2], s[3])
	for k in LANDS.size(): put.call("terra%d" % k, LANDS[k][1], LANDS[k][2], LANDS[k][3]); put.call("falo%d" % k, LANDS[k][4], LANDS[k][5], k)
	for k in GATES.size(): put.call("varco%d" % k, GATES[k][2], GATES[k][3], GATES[k][0] * 100 + GATES[k][1])
	put.call("passo", rx(-60), -60, 0); out["nomi"] = LANDS.map(func(l): return l[0])
	var area := []; area.resize(LANDS.size()); area.fill(0)
	for i in range(-130, 131):
		for j in range(-104, 98):
			if inland(i, j) > 0: area[region(i, j).x as int] += 1
	out["area"] = area; FileAccess.open(OUT + "regioni.json", FileAccess.WRITE).store_string(JSON.stringify(out))
	# La mappa delle regioni: solo il terreno, a colori piatti
	var hidden := []; var idm := own_mat("zone_id", {}); var kept: Material = world.get_node("terra").material_override
	for q in world.get_children():
		if q is Node3D and q.visible and q != cam and not q.name in ["terra", "mare"]: q.visible = false; hidden.append(q)
	for n in ["terra", "mare"]: world.get_node(n).material_override = idm
	var filters := root.get_children().filter(func(q): return q is CanvasLayer)
	for f in filters: f.visible = false
	root.msaa_3d = Viewport.MSAA_DISABLED; await shot("regioni_id", 3)
	for q in hidden: q.visible = true
	for n in ["terra", "mare"]: world.get_node(n).material_override = kept
	root.msaa_3d = Viewport.MSAA_4X; root.size = Vector2i(1920, 1080)
	# La veduta: da un'altura sopra il primo falò, col mondo che sfuma lontano
	sky("e8b98c", "a89a94", "5c6c80", "c89c80")
	for q in world.get_children():
		if q is WorldEnvironment: q.environment.fog_enabled = true; q.environment.fog_light_color = Color("a8988c"); q.environment.fog_density = 0.0055; q.environment.fog_sky_affect = 0.0
	for v in [["veduta", -46, 30, 13.0, -6, -90, -2.0], ["veduta2", -20, 58, 9.0, 84, -20, 2.0]]:
		var o: Vector3 = on(v[1], v[2]) + Vector3.UP * v[3]; aim(o, Vector3(v[4], v[6], v[5]), 42.0); await shot(v[0], 3)
	quit()
