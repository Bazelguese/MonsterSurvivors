extends "conquista.gd"
# Bozza usa e getta: tutta la mappa come un plastico. Un'unità qui sono dieci del gioco (240 x 180 = 2400 x 1800).
# xvfb-run -a -s "-screen 0 2880x1620x24" tools/godot.sh --fixed-fps 60 --path . --resolution 2880x1620 --script <questo file> -- <cartella>/ mondo
# Scrive mondo.png e mondo.json, con dove cade ogni nome sull'immagine.
const GORGE_KEYS := [[14, 100], [2, 76], [13, 58], [-5, 40], [6, 22], [-3, 6], [4, -10], [-3, -25], [3, -37], [12, -52], [3, -68], [6, -84]]
var gx := PackedFloat32Array() # dove sta il torrente, per ogni z da -100 a 100, a passi di mezzo
const GULLIES := [[[-3, 40], [-16, 34], [-30, 38], [-40, 32]], [[12, 58], [26, 52], [36, 58], [50, 52]], [[6, 24], [20, 20], [28, 26]]]
const CAMPS := [[-50, 66, 1], [-60, 6, 0], [-78, -44, 0], [-15, -47, 0], [46, -26, 0], [82, 12, 0], [58, 66, 0]]
const NAMES := [["Cerchio di pietre", -88, 70, 0], ["Lago nero", -84, 36, 0], ["Fonte calda", -108, 8, 0], ["Torre caduta", -26, 60, 0], ["Bosco morto", -40, -12, 0], ["Torbiera", -98, -26, 0], ["Villaggio vuoto", -100, -70, 0], ["Quercia folgorata", -62, -66, 0],
	["Le guglie", -30, -72, 1], ["Ossario", -29, -49, 1], ["Cascata", 6, -83, 1], ["Grande arco", 34, -62, 1], ["Grotte", 36, -36, 1],
	["Mulino spezzato", 34, 2, 2], ["Campi abbandonati", 70, -12, 2], ["Cratere", 86, -60, 2], ["Cresta di ferro", 104, -14, 2], ["Grande nido", 58, 36, 2], ["Bosco bruciato", 34, 78, 2], ["Rocca del boss", 100, 60, 2]]
func river() -> void:
	gx.resize(401)
	for i in 401:
		var z := 100.0 - i * 0.5; var k := 0
		while k < GORGE_KEYS.size() - 2 and GORGE_KEYS[k + 1][1] > z: k += 1
		var p := func(j: int) -> float: return GORGE_KEYS[clampi(j, 0, GORGE_KEYS.size() - 1)][0]
		var t := clampf((GORGE_KEYS[k][1] - z) / float(GORGE_KEYS[k][1] - GORGE_KEYS[k + 1][1]), 0, 1); gx[400 - i] = cubic_interpolate(p.call(k), p.call(k + 1), p.call(k - 1), p.call(k + 2), t) + n2(0, z, 6) * 1.6
func rx(z: float) -> float:
	var i := clampf((z + 100.0) * 2.0, 0, 399.9); return lerpf(gx[int(i)], gx[int(i) + 1], i - int(i))
func gorge(x: float, z: float) -> float: # quanto si è lontani dal torrente
	if z < -84.0: return Vector2(x - rx(-84), z + 84).length()
	return absf(x - rx(z)) / sqrt(1.0 + pow(rx(z + 0.5) - rx(z - 0.5), 2))
func path(list: Array, x: float, z: float) -> float:
	var best := 999.0; var p := Vector2(x, z)
	for k in list.size() - 1:
		var a := Vector2(list[k][0], list[k][1]); var b := Vector2(list[k + 1][0], list[k + 1][1]) - a
		best = minf(best, p.distance_to(a + b * clampf((p - a).dot(b) / b.length_squared(), 0, 1)))
	return best
func hill(x: float, z: float, cx: float, cz: float, r: float, h: float) -> float: return smoothstep(r, r * 0.25, Vector2(x - cx, z - cz).length()) * h
func house(o: Vector3, turn: float, s: float, broken := false) -> void:
	var b := Basis(Vector3.UP, turn); box("plank", o + Vector3.UP * 0.9 * s, Vector3(2.4, 1.8, 1.8) * s, b); box("dark", o + b * Vector3(0, 0.6 * s, 0.92 * s), Vector3(0.6, 1.1, 0.05) * s, b)
	for q in [-1, 1]:
		if not broken or q < 0: box("straw", o + b * Vector3(0, 2.15, q * 0.62) * s, Vector3(2.8, 0.18, 1.7) * s, b * Basis(Vector3.RIGHT, q * 0.72))
func mill(o: Vector3) -> void:
	pipe("grey", [o, o + Vector3.UP * 3, o + Vector3.UP * 6], [2.0, 1.6, 1.35], 9); pipe("straw", [o + Vector3.UP * 5.9, o + Vector3.UP * 8.2], [1.9, 0.1], 9, 0.0)
	for k in 4:
		var a := k * PI / 2 + 0.5; var d := Vector3(cos(a), sin(a), 0); var c := o + Vector3(0, 5.6, 1.9); var l := 5.2 if k != 2 else 2.4
		tube("plank", [c, c + d * l], 0.13, 5); var e := Vector3(-d.y, d.x, 0) * 0.95
		quad("canvas", c + d * 1.1, c + d * l, c + d * l + e, c + d * 1.1 + e); quad("canvas", c + d * l, c + d * 1.1, c + d * 1.1 + e, c + d * l + e)
func fort(o: Vector3) -> void: # la rocca del boss
	for q in [[0, 0, 3.0, 11.0], [-5.4, 2.4, 1.7, 7.0], [5.2, 2.8, 1.8, 6.4], [-3.6, -4.4, 1.6, 6.0], [4.6, -4.0, 1.6, 8.0]]:
		var p := o + Vector3(q[0], -0.6, q[1]); pipe("black", [p, p + Vector3.UP * q[3] * 0.5, p + Vector3.UP * q[3]], [q[2], q[2] * 0.82, q[2] * 0.9], 7, 0.05); 
		for i in 7: # una corona di schegge al posto del tetto
			var a: float = TAU * i / 7 + q[0]; var e: Vector3 = p + Vector3(cos(a) * q[2] * 0.8, q[3] - 0.4, sin(a) * q[2] * 0.8); shard("black", e, e + Vector3(cos(a) * q[2] * 0.45, q[2] * (0.9 + 0.8 * absf(sin(i * 2.3 + q[1]))), sin(a) * q[2] * 0.45), q[2] * 0.30)
		box("ember", p + Vector3(0, q[3] * 0.72, q[2] * 0.88), Vector3(0.5, 0.9, 0.1))
	for k in 5:
		var w: Array = [[-5.4, 2.4], [0, 4.6], [5.2, 2.8], [4.6, -4.0], [-3.6, -4.4], [-5.4, 2.4]]; var a := o + Vector3(w[k][0], 1.0, w[k][1]); var c := o + Vector3(w[k + 1][0], 1.0, w[k + 1][1]); box("black", (a + c) / 2, Vector3((c - a).length(), 4.2, 0.9), Basis(Vector3.UP, atan2(-(c - a).z, (c - a).x)))
	for k in 9: shard("black", o + Vector3(cos(k * 0.7) * 9, -0.5, sin(k * 0.7) * 7), o + Vector3(cos(k * 0.7) * 6.5, 4.0 + k % 3, sin(k * 0.7) * 5), 0.55)
	omni(o + Vector3(0, 5, 7), Color("a050ff"), 5.0, 18.0); omni(o + Vector3(0, 2, 5), Color("ff4030"), 3.0, 10.0)
func bones(o: Vector3, turn: float, s: float) -> void:
	var b := Basis(Vector3.UP, turn); var sp := []; var r := []
	for k in 12:
		sp.append(o + b * Vector3(-7 + k * 1.2, 3.6 + 0.9 * sin(k * 0.3) - 0.10 * maxf(k - 8, 0) * (k - 8), 0) * s); r.append((0.16 + 0.03 * k) * s)
	pipe("bone", sp, r, 6)
	for k in range(2, 10):
		for q in [-1, 1]:
			var c: Vector3 = sp[k]; pipe("bone", [c, c + b * Vector3(0, -0.3, q * 1.6) * s, c + b * Vector3(0.1, -2.2, q * 2.3) * s, c + b * Vector3(0.2, -4.0, q * 1.7) * s], [0.2 * s, 0.22 * s, 0.18 * s, 0.06 * s], 5)
	rock("bone", sp[11] + b * Vector3(1.6, -2.2, 0) * s, Vector3(2.0, 2.8, 1.4) * s, 3)
func mondo() -> void:
	var lakes := [[-84, 36, 15.0, 9.0], [-104, 6, 3.6, 2.6], [-110, 11, 3.0, 2.2], [-101, 12, 2.4, 1.8], [-100, -30, 5, 3.2], [-90, -22, 4.2, 3.0], [-107, -20, 3.6, 2.6], [-94, -36, 3.4, 2.2], [-85, -31, 3.0, 2.2]]
	river()
	var gor := func(x: float, z: float) -> float: x += n2(z, x, 4) * 3.0; z += n2(x, z, 5) * 3.0; var w := 4.6 + 3.6 * smoothstep(9, 0, absf(z - 20)); return maxf(w - gorge(x, z), maxf(2.6 - path(GULLIES[0], x, z), maxf(2.6 - path(GULLIES[1], x, z), 2.4 - path(GULLIES[2], x, z)))) + n2(x, z, 11) * 1.5
	var wide := func(x: float, z: float) -> float: return (1.0 - Vector2(x / 55.0, (z + 55) / 33.0).length()) * 34.0 + n2(x, z, 4) * 9
	var ramp := func(x: float, z: float) -> float: return minf(path([[-60, -30], [-30, -38]], x, z), path([[60, -34], [26, -40]], x, z))
	var isle := func(x: float, z: float) -> float: return Vector2(x - 5.4, z - 20.5).length()
	var rim := func(x: float, z: float) -> float: return maxf(gor.call(x, z), wide.call(x, z)) if isle.call(x, z) > 2.6 else -3.0
	var ponds := func(x: float, z: float) -> float:
		var r := -9.0
		for l in lakes: r = maxf(r, (1.0 - Vector2((x - l[0]) / l[2], (z - l[1]) / l[3]).length()) * minf(l[2], l[3]) + n2(x, z, 9) * 1.2)
		return r
	var road := func(x: float, z: float) -> float: x += n2(z, x, 2.2) * 9.0; z += n2(x, z, 2.6) * 7.0; return minf(path([[-50, 66], [-26, 60]], x, z), minf(path([[-50, 66], [-60, 6], [-78, -44], [-100, -70]], x, z), minf(path([[-60, 6], [-60, -30], [-30, -38], [-15, -46], [3, -38], [26, -40], [60, -34], [46, -26], [34, 2]], x, z), minf(path([[-50, 66], [-88, 70]], x, z), minf(path([[60, -34], [70, -12], [82, 12], [58, 36], [58, 66], [34, 78]], x, z), minf(path([[82, 12], [100, 60]], x, z), path([[60, -34], [86, -60]], x, z)))))))
	var second := func(x: float, z: float) -> float: return 1.0 if x > rx(z) else 0.0
	var mesas := [[-14, -66, 5.5], [22, -72, 6.5], [20, -51, 4.0], [-4, -76, 3.6], [44, -52, 4.6], [-44, -55, 4.2]]
	var high := func(x: float, z: float) -> float:
		var c: float = rim.call(x, z); var broad: bool = wide.call(x, z) >= gor.call(x, z); var h := n2(x, z, 1.6) * 5.0 * smoothstep(0, -9, c) + n2(x, z, 6) * 0.5
		h += hill(x, z, 100, 60, 20, 6.5) + hill(x, z, 58, 36, 9, 4.5) + hill(x, z, -88, 70, 12, 2.4) + hill(x, z, -70, 88, 16, 4) + hill(x, z, 116, -40, 18, 6) + hill(x, z, -118, 52, 14, 5) + hill(x, z, 78, 84, 14, 4)
		h += smoothstep(9, 2, path([[92, -30], [104, -14], [108, 6]], x, z)) * 5.0; var q := Vector2(x - 86, z + 60).length(); h += 3.0 * exp(-pow((q - 10) / 2.4, 2)) - smoothstep(9, 3, q) * 2.6
		h = lerpf(maxf(h, 0.0), 0.3, smoothstep(-1.5, 0.5, ponds.call(x, z))) - smoothstep(-0.6, 1.4, ponds.call(x, z)) * 1.6
		var down := (smoothstep(0, 1.4, c) * 3.0 + smoothstep(3.6, 5.0, c) * 2.6 + smoothstep(7.2, 8.6, c) * 2.4) if broad else smoothstep(0, 1.6, c) * 8.0
		down = lerpf(clampf(c / 12.0, 0, 1) * 8.0, down, smoothstep(1.4, 3.0, ramp.call(x, z))) if broad else down
		if broad and c > 3.0:
			for m in mesas: var e: float = m[2] - Vector2(x - m[0], z - m[1]).length() + n2(x, z, 8) * 2.4; down = minf(down, 8.0 - 2.6 * smoothstep(0, 1.0, e) - 2.4 * smoothstep(2.0, 3.0, e))
		return h * smoothstep(1.0, -1.5, c) - down - (smoothstep(2.2, 1.1, gorge(x, z)) * 1.0 * (0.35 if Vector2(x - 3, z + 37).length() < 2.2 else 1.0) if isle.call(x, z) > 2.6 else 0.0)
	dry = func(x: float, z: float) -> float: return smoothstep(-0.9, 0.7, rim.call(x, z))
	var burnt := func(x: float, z: float) -> float: return maxf(smoothstep(17, 9, Vector2(x - 34, z - 78).length()), maxf(smoothstep(16, 8, Vector2(x - 100, z - 60).length()), maxf(smoothstep(13, 8, Vector2(x - 86, z + 60).length()), 0.75 * smoothstep(16, 9, Vector2(x + 40, z + 12).length()))))
	# La terra; l'acqua è a due quote, quella in basso e quella dei laghi.
	land = MOOR.duplicate(); land.merge({"sea": -8.5, "far_tint": Vector3(1.55, 1.12, 0.74), "grid": 5.0, "cliff": 0.60, "road_wide": 0.0, "roads": roads([])}); up = high; var sx := 0.5; var nx := 488; var nzz := 368; var tall := PackedFloat32Array(); tall.resize((nx + 1) * (nzz + 1)); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nzz + 1:
		for i in nx + 1: tall[j * (nx + 1) + i] = high.call(i * sx - 122, j * sx - 92)
	for j in nzz + 1:
		for i in nx + 1:
			var g := func(a: int, b: int) -> float: return maxf(tall[clampi(b, 0, nzz) * (nx + 1) + clampi(a, 0, nx)], -8.5)
			var x := i * sx - 122; var z := j * sx - 92
			st.set_normal(Vector3(g.call(i - 1, j) - g.call(i + 1, j), 2 * sx, g.call(i, j - 1) - g.call(i, j + 1)).normalized()); st.set_uv(Vector2(tall[j * (nx + 1) + i], dry.call(x, z))); st.set_color(Color(clampf(road.call(x, z) / 2.0, 0, 1), 0, 0)); st.set_uv2(Vector2(second.call(x, z), burnt.call(x, z))); st.add_vertex(Vector3(x, g.call(i, j), z))
	for j in nzz:
		for i in nx:
			var a := j * (nx + 1) + i
			for q in [a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1]: st.add_index(q)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = own_mat("suolo2", land); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED; world.add_child(m)
	for k in lakes.size(): # lo specchio dei laghi
		var l: Array = lakes[k]; var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(l[2], l[3]) * 3.4; w.mesh = pm; w.position = Vector3(l[0], -0.35, l[1]); w.cast_shadow = 0; w.material_override = paint(12, "123a44" if k == 0 else ("1c6468" if k < 4 else "2c3a2c")); world.add_child(w)
	# Il bordo del plastico
	for q in [[0, 92.4, 244, 0.8], [0, -92.4, 244, 0.8]]: box("board", Vector3(q[0], -8.6, q[1]), Vector3(q[2], 7, q[3]))
	for q in [-122.4, 122.4]: box("board", Vector3(q, -8.6, 0), Vector3(0.8, 7, 185.6))
	# Piante
	var stay := func(x: float, z: float) -> bool: return rim.call(x, z) > -1.2 or ponds.call(x, z) > -0.8 or road.call(x, z) < 1.4
	var all := Rect2(-120, -90, 240, 180); var one := func(x: float, z: float) -> bool: return stay.call(x, z) or second.call(x, z) > 0.5
	var two := func(x: float, z: float) -> bool: return stay.call(x, z) or second.call(x, z) < 0.5 or burnt.call(x, z) > 0.4
	sow("a", [0, 1, 4], 9000, Vector2(0.9, 1.7), one, -0.12, all); sprouts("a", "3c4a32", "8a9460"); sow("b", [2, 3], 2600, Vector2(1.0, 1.7), one, 0.04, all); sprouts("b", "3a4230", "6c7048", "d8b03c")
	sow("c", [0, 1, 4], 8000, Vector2(0.9, 1.7), two, -0.10, all); sprouts("c", "6a5630", "c8a662"); sow("d", [2, 3], 1600, Vector2(1.0, 1.7), two, 0.06, all); sprouts("d", "4c3c28", "8a6c40", "c8683c")
	sow("e", [0, 1], 900, Vector2(1.6, 2.6), func(x, z): return ponds.call(x, z) < -2.6 or ponds.call(x, z) > -0.4 or x < -118, -1.0, Rect2(-120, -46, 60, 96)); sprouts("e", "4f5c30", "93984e")
	for k in 700:
		var x := rng.randf_range(-117, 117); var z := rng.randf_range(-87, 87); var n := n2(x, z, 5)
		if n < 0.02 or stay.call(x, z) or burnt.call(x, z) > 0.2 or Vector2(x + 50, z - 66).length() < 6: continue
		tree(["bushy", "round", "gnarled", "umbrella"][k % 4], on(x, z, -0.1), rng.randf_range(0.7, 1.25), k, Color(0.50, 0.62, 0.38) if second.call(x, z) < 0.5 else Color(0.82, 0.62, 0.36))
	for g in [[-40, -12, 15, 80, "bark"], [34, 78, 15, 90, "coal"]]: # il bosco morto e quello bruciato
		for k in g[3]:
			var a: float = k * 2.4; var r: float = sqrt(float(k) / g[3]) * g[2]; var x: float = g[0] + cos(a) * r; var z: float = g[1] + sin(a) * r * 0.8
			if stay.call(x, z) or r < 3 and g[4] == "bark": continue
			var o := on(x, z, -0.2); var h := 2.6 + 1.6 * absf(sin(k * 1.7)); pipe(g[4], [o, o + Vector3(0.2 * sin(k), h * 0.55, 0), o + Vector3(0.4 * sin(k), h, 0.1)], [0.32, 0.22, 0.05], 5)
			for q in 3: var w: float = k + q * 2.1; pipe(g[4], [o + Vector3.UP * h * (0.45 + q * 0.15), o + Vector3(cos(w) * 1.1, h * (0.72 + q * 0.12), sin(w) * 0.8)], [0.13, 0.02], 4)
	# I luoghi
	stones(Vector2(-88, 70), 5.6, 11); stones(Vector2(-88, 70), 2.4, 5)
	for h in [[-78, 31, 0.3], [-73, 35, -0.5], [-76, 40, 1.2]]: hut(Vector3(h[0], 1.4, h[1]), h[2])
	pier(Vector3(-67.5, 0.7, 36), Vector3(-72, 1.1, 35.5)); stump(on(-40, -12, -0.3), 3.0, 4.2, 2)
	for k in 7: mangrove(on([-103, -96, -88, -108, -93, -98, -84][k], [-24, -19, -27, -29, -40, -35, -37][k], -1.0), 0.32, k)
	for k in 10: house(on(-100 + cos(k * 0.75) * (4 + k * 0.7), -70 + sin(k * 0.75) * (3 + k * 0.55)), k * 0.9, 1.0 + 0.15 * (k % 3), k % 3 == 1)
	tree("gnarled", on(-62, -66, -0.2), 3.4, 1.0, Color(0.42, 0.40, 0.34)); omni(on(-62, -66) + Vector3(0, 7, 3), Color("ffe870"), 4.0, 12.0); shard("glow", on(-62, -66) + Vector3(0.6, 14, 0), on(-62, -66) + Vector3(-0.4, 6.5, 0.6), 0.28)
	var t := on(-26, 60, -0.4); pipe("grey", [t, t + Vector3.UP * 2.6, t + Vector3.UP * 4.4], [2.2, 2.0, 1.9], 9); pipe("grey", [t + Vector3(2.4, 1.6, 1.0), t + Vector3(6.0, 1.7, 2.0), t + Vector3(9.4, 1.6, 2.8)], [1.9, 1.8, 1.7], 9); pipe("straw", [t + Vector3(9.4, 1.6, 2.8), t + Vector3(12.2, 1.5, 3.6)], [2.1, 0.1], 9, 0.0)
	for k in 15: var a := k * 2.4; var r := sqrt(k) * 2.9; spire(-30 + cos(a) * r, -74 + sin(a) * r * 0.75, 0.9 + 0.5 * absf(sin(k * 1.9)), k)
	bones(on(-29, -51), 0.12, 1.25); arch(on(34, -62, -0.3), 0.35, 1.9)
	for q in [[2.6, 0.8, -4.6, -88.5, -86.6], [3.0, -4.6, -8.2, -86.6, -84.0]]: # la cascata, a due salti
		for i in 6:
			var x0: float = 6.5 - q[0] + i * q[0] / 3; var x1: float = x0 + q[0] / 3 * 0.96; quad("foam" if i % 2 else "fall", Vector3(x0, q[1], q[3]), Vector3(x1, q[1], q[3]), Vector3(x1, q[2], q[4]), Vector3(x0, q[2], q[4]))
	for k in 5: var c := on(36 + k * 3.0, -33 + sin(k * 2.0) * 2.0, 1.4); rock("red", c + Vector3(0, -1.6, -0.8), Vector3(2.6, 4.0, 2.0), k + 40); box("dark", c + Vector3(0, -0.4, 1.0), Vector3(1.3, 1.9, 0.7))
	mill(on(34, 2, -0.2)); house(on(39.5, 4.5), 0.5, 1.2, true)
	for r in 5: # i campi abbandonati
		for c in 14: plant("wheat", c % 2, on(59 + c * 1.6, -19 + r * 3.0 + 0.4 * sin(c * 2.0)), 1.9)
	sprouts("wheat", "7a5c2a", "e0b858"); house(on(78, -20), -0.4, 1.7); house(on(83, -16), 0.7, 1.2, true)
	for k in 6: pipe("straw", [on(62 + k * 3.4, -3 + sin(k * 2.2), 0.7), on(63.4 + k * 3.4, -3 + sin(k * 2.2), 0.7)], [0.75, 0.75], 9, 0.0)
	rock("ore", on(86, -60, -0.8), Vector3(3.6, 5.0, 3.2), 4); omni(on(86, -60) + Vector3(0, 3, 4), Color("8fd8f0"), 4.0, 12.0)
	for k in 9: var a := k * 0.7; shard("vein", on(86, -60) + Vector3(cos(a) * 2.8, 0.5, sin(a) * 2.6), on(86, -60) + Vector3(cos(a) * 3.7, 2.6, sin(a) * 3.4), 0.24)
	for k in 26: var w := k / 25.0; var c := Vector2(92, -30).lerp(Vector2(104, -14), w * 2) if w < 0.5 else Vector2(104, -14).lerp(Vector2(108, 6), w * 2 - 1); var o := on(c.x + sin(k * 3.0) * 1.6, c.y, -0.4); shard("ore", o, o + Vector3(1.4 + sin(k), 3.0 + 2.4 * absf(sin(k * 2.3)), -0.8), 0.7)
	var nest := on(58, 36, 0.2)
	for k in 46: var a := k * 0.55; var r := 3.6 + 0.5 * sin(k * 2.0); pipe("bark", [nest + Vector3(cos(a) * r, 0.3 + 0.35 * (k % 4), sin(a) * r), nest + Vector3(cos(a + 0.9) * r, 0.6 + 0.35 * (k % 4), sin(a + 0.9) * r)], [0.22, 0.10], 4)
	for k in 3: rock("bone", nest + Vector3(cos(k * 2.1) * 1.3, 0.2, sin(k * 2.1) * 1.2), Vector3(0.9, 1.7, 0.9), k)
	fort(on(100, 60, -0.3))
	for k in 5: stones(Vector2([5.4, -112, 112, -14, 90][k], [20.5, -8, 30, 84, 34][k]), [1.3, 2.4, 2.6, 2.4, 2.2][k], 5)
	tree("gnarled", on(5.4, 20.5), 0.8, 1.0, Color(0.95, 0.60, 0.72)) # l'isola in mezzo alla gola
	for q in [[-88, 70], [-26, 60], [-40, -12], [-98, -28], [-100, -70], [-30, -72], [34, -62], [34, 2], [70, -12], [86, -60], [58, 36], [100, 60], [-62, -66], [2, -37]]: # terra nemica
		for k in 7: var a := k * 0.9 + 0.3; var x: float = q[0] + cos(a) * 8.5; var z: float = q[1] + sin(a) * 7; if absf(x) < 119 and absf(z) < 89 and up.call(x, z) > -8.3: plant("flags", 6, on(x, z), 3.0)
	for c in CAMPS:
		var o := on(c[0], c[1]); tent(o + Vector3(2.6, 0, -1.8), -0.7); tent(o + Vector3(-2.4, 0, -1.8), 0.6)
		for k in 7: var a := TAU * k / 7 + 0.3; plant("own", 6, on(c[0] + cos(a) * 5.6, c[1] + sin(a) * 4.8), 2.8)
		if c[2]: blaze(o, 1.6, 6.0, 14.0)
	sprouts("own", "3a2c22", "6a5440", "d89a2c")
	done({"rock": rocky(["8a624a", "9c7054", "b28462"], ["5a382c", "84503a", "a8704e"], {"edge": 0.7}), "grey": rocky(["5a6448", "6c7650", "808860"], ["42484a", "565c5c", "70746a"]), "red": rocky(["8a624a", "9c7054", "b28462"], ["5a382c", "84503a", "a8704e"], {"edge": 0.7}), "canvas": paint(12, "a08a62"), "canvas2": paint(12, "8a744c"), "black": rocky(["2c2630", "38303c", "443a48"], ["17131b", "231d28", "302836"]), "coal": paint(12, "1a1618"), "ember": paint(8, "b01c10", 0.7), "ore": rocky(["4a5660", "5c6a74", "74828a"], ["262c34", "3a444e", "56646e"], {"edge": 0.55}), "vein": paint(8, "8fe0ff", 1.6), "glow": paint(8, "fff0a0", 2.2), "foam": paint(8, "8fb4b0"), "fall": paint(8, "46807f"), "board": paint(12, "3a281c")})
	light(Vector3(-9, 9, 5), "ffe6c4", 1.25, "8c9cac", 0.85, "3a322e", 0.0)
	for q in world.get_children():
		if q is DirectionalLight3D: q.directional_shadow_max_distance = 520; q.shadow_bias = 0.08
		if q is MeshInstance3D and q.mesh is PlaneMesh and q.mesh.size.x > 1000: q.material_override = paint(8, "17120f"); q.position.y = -12.0

func go() -> void:
	var args := OS.get_cmdline_user_args(); OUT = args[0]; DIR = HERE.path_join("../../hub/sorgenti/").simplify_path() + "/"; var big := Vector2i(2880, 1620)
	root.size = big; root.msaa_3d = Viewport.MSAA_4X; RenderingServer.directional_shadow_atlas_set_size(8192, true)
	await begin(); rng.seed = 5; nz.seed = 11; nz.frequency = 0.02; night = false; far_tone = "17120f"; cam.far = 900; mondo()
	var t := deg_to_rad(56); aim(Vector3(0, -3, 1) + Vector3(0, sin(t), cos(t)) * 420, Vector3(0, -6, 2), 24.2); await shot("mondo", 4)
	var out := {}
	for n in NAMES: var p := cam.unproject_position(on(n[1], n[2])); out[n[0]] = [p.x, p.y, n[3]]
	var today := []
	for i in 97: var u := (i % 24) * 2.0; var e := (i / 24) % 4; var p := cam.unproject_position(on([-116.0 + u, -68.0, -68.0 - u, -116.0][e], [38.0, 38.0 + u, 86.0, 86.0 - u][e])); today.append([p.x, p.y])
	out["oggi"] = today; var k := 0
	for c in CAMPS: var p := cam.unproject_position(on(c[0], c[1])); out["campo%d" % k] = [p.x, p.y, 10 + c[2]]; k += 1
	for n in [["Il passo", 3, -37], ["L'isola", 5.4, 20.5], ["gola", 4, 66]]: var p := cam.unproject_position(on(n[1], n[2])); out[n[0]] = [p.x, p.y, 20]
	FileAccess.open(OUT + "mondo.json", FileAccess.WRITE).store_string(JSON.stringify(out)); root.size = Vector2i(1920, 1080)
	for v in [["lago", -80, 38, 34, 62], ["ossario", -26, -48, 38, 66], ["cratere", 86, -60, 40, 52], ["rocca", 98, 58, 30, 62]]:
		var w := deg_to_rad(v[3]); var at := on(v[1], v[2]) + Vector3(0, 2, 0); aim(at + Vector3(0, sin(w), cos(w)) * v[4], at, 34.0); await shot("mondo_" + v[0], 3)
	quit()
