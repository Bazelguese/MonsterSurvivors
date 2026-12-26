extends Control
var d: Node3D
var t := 0.0
const INK := Color(.035, .03, .08)
const CREAM := Color(1, .98, .93)
var fio := [["Attacco base", 0, 14, ""], ["Flame Lance", 15, 36, "REAZIONE"], ["Flèche", 40, 90, "CHIUDE!"], ["Flare", 15, 22, "REAZIONE"], ["Second Wind", 25, 0, ""]]
var cic := [["Attacco base", 0, 12, "DEBOLE!"], ["Water Jet", 15, 49, "DEBOLE!"], ["Downpour", 25, 44, "DEBOLE!"], ["Maelstrom", 25, 32, "DEBOLE!"], ["Bubble Guard", 15, 0, ""]]
func k(ks: Array): return d.key(t, ks)
func para(r: Rect2, sk: float) -> PackedVector2Array: return PackedVector2Array([r.position + Vector2(sk, 0), Vector2(r.end.x + sk, r.position.y), r.end - Vector2(sk, 0), Vector2(r.position.x - sk, r.end.y)])
func slab(r: Rect2, sk: float, c: Color) -> void: draw_colored_polygon(para(r, sk), c)
func txt(at: Vector2, s: String, z: int, c: Color, al := 0.0, f: Font = null, out := 0, oc := INK) -> float:
	f = f if f else ElectricUi.title_font()
	if out > 0: ElectricUi.letters(self, f, at, s, z, oc, 0, al, out)
	return ElectricUi.letters(self, f, at, s, z, c, 0, al)
func _draw() -> void:
	var on: float = k([[3.0, 0.0], [3.35, 1.0, 4], [7.75, 1.0], [7.95, 0.0, 3]])
	var bars: float = k([[3.0, 0.0], [3.35, 1.0, 4], [8.0, 1.0], [8.2, 0.0], [10.7, 0.0], [10.9, 1.0]])
	# bande nere da cinema nei momenti forti
	var cine: float = k([[0.0, 1.0], [2.9, 1.0], [3.2, 0.0], [7.8, 0.0], [8.2, 1.0], [11.0, 1.0], [11.5, 0.0], [13.0, 0.0], [13.4, .6], [14.6, .6], [15.0, 0.0]])
	draw_rect(Rect2(0, 0, 1920, 84 * cine), Color.BLACK); draw_rect(Rect2(0, 1080 - 84 * cine, 1920, 84 * cine), Color.BLACK)
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, k([[0.0, 1.0], [.5, 0.0]])))
	title(); boss_bar(bars)
	if on > .01: fan(on)
	strip(bars); names(); numbers(); cut_in(); defense()
func title() -> void:
	var a: float = k([[1.05, 0.0], [1.2, 1.0, 2], [1.85, 1.0], [2.1, 0.0]])
	if a < .01: return
	var x: float = k([[1.05, -900.0], [1.25, 110.0, 2], [1.85, 150.0, 0], [2.1, -900.0, 3]])
	draw_set_transform(Vector2(x, 860), -.05); slab(Rect2(-300, -150, 1110, 190), 40, INK); slab(Rect2(-300, 40, 1010, 12), 3, d.CORR)
	txt(Vector2(14, 8), "RAMPASSO", 190, CREAM); txt(Vector2(20, -118), "DIVORATO DALLA CORRUZIONE", 34, Color(1, .5, .85)); draw_set_transform(Vector2.ZERO)
func boss_bar(a: float) -> void:
	if a < .01: return
	var y := -140 * (1 - a); var hp: float = k([[9.75, .78], [9.8, .74], [10.55, .74], [10.6, .58], [15.03, .58], [15.1, .55]]); var lag: float = k([[10.9, .78], [11.6, .58], [15.3, .58], [15.8, .55]])
	draw_set_transform(Vector2(790, 40 + y), .012); slab(Rect2(-40, -26, 1200, 58), 16, Color(INK, .88)); txt(Vector2(0, 20), "RAMPASSO", 52, CREAM)
	slab(Rect2(245, -12, 810, 26), 8, Color(.2, .16, .28)); slab(Rect2(245, -12, 810 * lag, 26), 8, CREAM); slab(Rect2(245, -12, 810 * hp, 26), 8, Color(1, .2, .3)); slab(Rect2(247, -12, 810 * hp - 4, 7), 2, Color(1, .55, .55))
	for i in 5:
		var c := Vector2(262 + i * 34, 46); var q := PackedVector2Array([c + Vector2(0, -11), c + Vector2(11, 0), c + Vector2(0, 11), c + Vector2(-11, 0)]); draw_colored_polygon(q, d.GOLD if i < (2 if t < 10.6 else (3 if t < 15.05 else 4)) else Color(INK, .8)); q.append(q[0]); draw_polyline(q, CREAM, 2, true)
	draw_set_transform(Vector2.ZERO)
func fan(a: float) -> void:
	var f: bool = t > 5.75; var list: Array = fio if f else cic; var col: Color = Color(1, .3, .16) if f else Color(.25, .5, 1)
	var sel: float = k([[4.15, 1.0], [4.27, 2.0, 2], [4.8, 2.0], [4.92, 3.0, 2], [5.7, 3.0], [5.75, 1.0], [6.9, 1.0], [7.02, 2.0, 2]]); var now := int(roundf(sel))
	if t > 5.5 and t < 6.05: return
	if t < 7: a = minf(a, k([[5.4, 1.0], [5.5, 0.0], [6.0, 0.0], [6.3, 1.0, 4]]))
	var o: Vector2 = d.cam.unproject_position(d.F + Vector3.UP * 1.2) + Vector2(215, 96)
	for pass_ in 2:
		for i in 5:
			if (i == now) != (pass_ == 1): continue
			var q := i - sel; var in_ := clampf(a * 1.5 - i * .1, 0, 1.1); var at := o + Vector2(-34 * q * q * .55 + (1 - in_) * -190, q * 58 + signf(q) * minf(absf(q), 1) * 26)
			draw_set_transform(at, deg_to_rad(q * 5.5 - 2), Vector2.ONE * (.4 + .42 * in_))
			var al := clampf(in_, 0, 1)
			if i == now:
				var pop: float = 1 + .06 * d.bump(t, 7.74, .03, .12)
				draw_set_transform(at, deg_to_rad(-2.5), Vector2.ONE * pop * .84); slab(Rect2(-40, -58, 610, 124), 26, INK); slab(Rect2(-28, -49, 588, 104), 22, col); slab(Rect2(78, -40, 474, 86), 18, CREAM)
				txt(Vector2(18, 38), str(i + 1), 112, CREAM, .5, null, 14); txt(Vector2(104, 14), list[i][0].to_upper(), 62, INK); txt(Vector2(98, 40), "%d FOCUS" % list[i][1], 26, col)
				if list[i][2] > 0: txt(Vector2(480, 36), str(list[i][2]), 92, col, .5, null, 14)
				if list[i][3] != "": slab(Rect2(520, -84, 170, 42), 9, INK); slab(Rect2(524, -80, 162, 34), 8, d.GOLD if list[i][3] == "DEBOLE!" else (Color(1, .3, .2) if list[i][3] == "CHIUDE!" else Color(.5, .95, 1))); txt(Vector2(605, -52), list[i][3], 32, INK if list[i][3] != "CHIUDE!" else CREAM, .5)
			else:
				slab(Rect2(0, -26, 380, 52), 11, Color(INK, .9 * al)); slab(Rect2(0, -26, 9, 52), 11, Color(col, al)); txt(Vector2(34, 15), str(i + 1), 40, Color(col.lightened(.25), al), .5); txt(Vector2(60, 14), list[i][0], 38, Color(CREAM, al)); txt(Vector2(350, 13), str(list[i][1]), 32, Color(.6, .8, 1, al), 1)
				if list[i][3] != "": draw_circle(Vector2(384, 0), 9, Color(d.GOLD if list[i][3] == "DEBOLE!" else Color(.5, .95, 1), al))
	draw_set_transform(Vector2.ZERO)
func names() -> void:
	for s in [[3.05, 5.45, "CICLOMEDA", Color(.25, .5, 1)], [6.05, 7.9, "FIORETTO", Color(1, .3, .16)]]:
		var a: float = k([[s[0], 0.0], [s[0] + .3, 1.0, 4], [s[1], 1.0], [s[1] + .12, 0.0]])
		if a < .01 or t < s[0] or t > s[1] + .12: continue
		var p: Vector2 = d.cam.unproject_position(d.F) + Vector2(-250 - 260 * (1 - a), 92)
		draw_set_transform(p, -.055); slab(Rect2(-6, 12, 330, 9), 2, s[3]); txt(Vector2(0, 8), s[2], 100, Color(CREAM, clampf(a, 0, 1)), 0, null, 22, Color(INK, clampf(a, 0, 1))); draw_set_transform(Vector2.ZERO)
func strip(a: float) -> void:
	if a < .01: return
	var y := 1000 + 130 * (1 - a); var who := 0 if t < 5.75 else (1 if t < 12.4 else 3)
	var l := [["ciclo", "CICLOMEDA", 77, 1.0, Color(.25, .5, 1)], ["fio", "FIORETTO", 98, 1.0, Color(1, .3, .16)], ["forte", "FORTEZZUGA", 154, .92, Color(.62, .68, .78)], ["tamer", "TU", 86, .86, Color(1, .82, .25)]]
	for i in 4:
		var o := i == who; draw_set_transform(Vector2(58 + i * 236, y - (16 if o else 0)), -.02)
		slab(Rect2(0, 0, 214, 62), 13, INK); slab(Rect2(3, 3, 208, 56), 12, l[i][4] if o else Color(.09, .08, .17)); slab(Rect2(0, 56, 214, 6), 1, l[i][4])
		var tx: Texture2D = d.actors[l[i][0]].tex; var fl: bool = d.actors[l[i][0]].flip
		draw_texture_rect_region(tx, Rect2(6, -14, 72, 72), Rect2(60, 0, 130, 130) if i == 3 else Rect2([10, 0, 0][i] if fl else [10, 100, 120][i], [10, 30, 70][i], [236, 156, 136][i], [236, 156, 136][i]))
		txt(Vector2(84, 28), l[i][1], 29, INK if o and i == 3 else CREAM); slab(Rect2(84, 36, 112, 10), 3, Color(0, 0, 0, .6)); slab(Rect2(84, 36, 112 * l[i][3], 10), 3, Color(.45, 1, .5))
	draw_set_transform(Vector2(1560, y), -.02); slab(Rect2(0, 0, 300, 62), 13, INK); slab(Rect2(4, 4, 292, 54), 12, Color(.25, .2, .06)); slab(Rect2(4, 4, 292 * k([[10.5, .8], [10.9, .93], [14.6, .93], [15.1, 1.0]]), 54), 12, Color(.86, .66, .16)); txt(Vector2(150, 44), "ALL-OUT", 48, CREAM, .5, null, 12)
	draw_set_transform(Vector2(1040, y + 8), -.02); txt(Vector2(0, 22), "FOCUS", 28, Color(.6, .8, 1)); slab(Rect2(0, 30, 420, 16), 4, INK); slab(Rect2(2, 32, 416 * k([[7.74, .75], [8.0, .35, 2], [14.6, .35], [14.9, .5, 2]]), 12), 3, Color(.35, .7, 1)); draw_set_transform(Vector2.ZERO)
func numbers() -> void:
	for n in [[9.77, "38", 130, Vector3(-3.0, 2.9, 0), Color(1, .5, .2)], [10.57, "135", 240, Vector3(-3.4, 2.5, 0), Color(1, .25, .1)]]:
		var g: float = t - n[0]
		if g < 0 or g > (.7 if n[2] < 200 else 1.0): continue
		var p: Vector2 = d.cam.unproject_position(d.B + n[3]) + Vector2(-80 * g, -60 * g); var s: float = 1 + 1.6 * maxf(1 - g / .1, 0) ; var a := clampf((.95 - g) * 5, 0, 1)
		draw_set_transform(p, -.09, Vector2.ONE * s); txt(Vector2.ZERO, n[1], n[2], Color(CREAM, a), .5, null, 54, Color(INK, a)); ElectricUi.letters(self, ElectricUi.title_font(), Vector2.ZERO, n[1], n[2], Color(n[4], a), 0, .5, 26); txt(Vector2.ZERO, n[1], n[2], Color(CREAM, a), .5)
		if n[2] > 200: slab(Rect2(-190, 34, 380, 62), 14, Color(INK, a)); txt(Vector2(0, 82), "VAPORE  +20", 54, Color(d.GOLD, a), .5)
		draw_set_transform(Vector2.ZERO)
func cut_in() -> void:
	if t < 8.72 or t > 9.42: return
	var o: float = k([[8.72, 0.0], [8.84, 1.0, 2], [9.3, 1.0], [9.42, 0.0, 3]]); var h := 270 * o; var y0 := 520.0; var red := Color(.95, .16, .1)
	var pts := PackedVector2Array([Vector2(-20, y0 - h + 110), Vector2(1940, y0 - h - 110), Vector2(1940, y0 + h - 60), Vector2(-20, y0 + h + 110)])
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, .55 * o)); draw_colored_polygon(pts, red)
	for i in 46:
		var y := y0 - h + 120 + fmod(i * 97.3, 1.0 * maxf(h * 2 - 160, 1)); var x := fmod(i * 331.0 - (t - 8.7) * (5200 + i % 7 * 700), 2700.0); if x < 0: x += 2700
		slab(Rect2(x - 500, y - 40, 260 + i % 5 * 90, 3 + i % 4 * 4), 0, [Color(1, .5, .15), Color(.55, .03, .08), Color(1, .85, .5)][i % 3])
	var tx: Texture2D = d.actors.fio.tex; var fl: bool = d.actors.fio.flip; var x0: float = k([[8.72, 1500.0], [8.86, 10.0, 2], [9.3, -50.0, 0], [9.42, -1500.0, 3]])
	# solo la fascia: il mostro e' ritagliato dentro
	var clip := PackedVector2Array(); var uv := PackedVector2Array(); var z := 1120.0; var top := y0 - 560.0
	var box := PackedVector2Array([Vector2(x0, top), Vector2(x0 + z, top), Vector2(x0 + z, top + z), Vector2(x0, top + z)])
	for pc in Geometry2D.intersect_polygons(pts, box):
		clip = pc; uv.clear()
		for c in clip: var u: Vector2 = (c - Vector2(x0, top)) / z; u.x = (1 - u.x) if fl else u.x; uv.append(Vector2(.40 + u.x * .58, .16 + u.y * .58) if not fl else Vector2(u.x * .46, .345 + u.y * .46))
		draw_polygon(clip, PackedColorArray([Color.WHITE]), uv, tx)
	draw_line(pts[0], pts[1], CREAM, 12, true); draw_line(pts[3], pts[2], CREAM, 12, true)
	var s: float = k([[8.86, 2.4], [8.98, 1.0, 2], [9.3, 1.05, 0]]); if t > 8.86 and t < 9.36: draw_set_transform(Vector2(1370, 700), -.1, Vector2.ONE * s); txt(Vector2.ZERO, "CHIUDE!", 250, CREAM, .5, null, 60); txt(Vector2(120, 70), "FLÈCHE", 76, d.GOLD, .5, null, 26); draw_set_transform(Vector2.ZERO)
func defense() -> void:
	var a: float = k([[12.35, 0.0], [12.5, 1.0, 2], [12.95, 1.0], [13.1, 0.0, 3]])
	if a > .01 and t < 13.1:
		draw_set_transform(Vector2(960 + (1 - a) * (1700 if t < 12.7 else -1700), 330), -.05); slab(Rect2(-1100, -80, 2200, 130), 20, INK); slab(Rect2(-1100, 50, 2200, 12), 2, d.CORR); txt(Vector2(0, 28), "TOCCA A LUI", 130, Color(1, .3, .35), .5); draw_set_transform(Vector2.ZERO)
	var c: Vector2 = d.cam.unproject_position(d.F + Vector3.UP * 1.1)
	if t > 13.5 and t < 14.6:
		var u := (t - 13.5) / 1.1; var r := lerpf(560, 128, u); var al := clampf(u * 5, 0, 1); var hot: Color = d.CORR.lerp(d.GOLD, clampf((u - .8) * 6, 0, 1))
		draw_arc(c, 128, 0, TAU, 96, Color(INK, .8), 18, true); draw_arc(c, 128, 0, TAU, 96, CREAM, 7, true)
		draw_arc(c, r, 0, TAU, 128, Color(hot, .25 * al), 34, true); draw_arc(c, r, 0, TAU, 128, Color(hot, al), 11, true)
		for i in 4: var v := Vector2.from_angle(i * PI / 2 + u * 1.6); draw_colored_polygon(PackedVector2Array([c + v * (r - 26), c + v * (r + 34) + v.orthogonal() * 20, c + v * (r + 34) - v.orthogonal() * 20]), Color(hot, al))
		draw_set_transform(Vector2(1500, 880), -.04); slab(Rect2(-200, -46, 470, 70), 15, Color(INK, .9)); txt(Vector2(-170, 6), "SPAZIO", 44, d.GOLD); txt(Vector2(-20, 6), "para", 40, CREAM); txt(Vector2(80, 6), "SHIFT", 44, Color(.5, .9, 1)); txt(Vector2(190, 6), "schiva", 34, CREAM); draw_set_transform(Vector2.ZERO)
	var g := t - 14.6
	if g >= 0: draw_rect(Rect2(0, 0, 1920, 1080), Color(1, .97, .85, .75 * clampf(1 - g / .07, 0, 1)))
	if g >= .02 and g < 1.1:
		var s := 1 + 1.5 * maxf(1 - g / .1, 0); var al := clampf((1.05 - g) * 6, 0, 1); draw_set_transform(Vector2(1010 + 40 * g, 400), -.09, Vector2.ONE * s); txt(Vector2.ZERO, "PARATA!", 250, Color(d.GOLD, al), .5, null, 60, Color(INK, al)); draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, k([[16.1, 0.0], [16.5, 1.0]])))
