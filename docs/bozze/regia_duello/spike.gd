extends Node3D
# Prova girata (usa e getta): la nuova regia del duello, con gli effetti veri del gioco.
const B := Vector3(6.4, 0, -2.6)
const T := Vector3(-5.4, 0, 1.4)
var dir: Vector3 = (B - T).normalized()
var side: Vector3 = Vector3(-dir.z, 0, dir.x)
var F: Vector3 = T + dir * 5.0
var SA: Vector3 = T + dir.rotated(Vector3.UP, deg_to_rad(29)) * 5.5
var SB: Vector3 = T + dir.rotated(Vector3.UP, deg_to_rad(80)) * 3.8
const FIRE := Color(1.0, .36, .12)
const WATER := Color(.25, .5, 1.0)
const GOLD := Color(1.0, .85, .3)
const CORR := Color(.78, .2, 1.0)
var clock := 0.0
var frame := 0
var from := 0
var to := 100000
var step := 1
var folder := ""
var stills: PackedFloat32Array = []
var cam: Camera3D
var att: Node
var vol: Node
var filt: Node
var hud: Control
var ground: ShaderMaterial
var sky: ShaderMaterial
var actors: Dictionary = {}
var plants: Array[ShaderMaterial] = []
var fogs: Array[MeshInstance3D] = []
var ghosts: Array[Dictionary] = []
var motes: MultiMesh
var embers: MultiMesh
var glows: Dictionary = {}
var fired := 0
var events: Array = []
var card := Basis()
var waves: Array = []
var spots: Array = []
var ghost_next := 0.0

static func e(k: float, m: int) -> float:
	k = clampf(k, 0, 1)
	match m:
		0: return k
		1: return k * k * (3 - 2 * k)
		2: return 1 - pow(1 - k, 3)
		3: return k * k * k
		4: return 1 + 2.7 * pow(k - 1, 3) + 1.7 * pow(k - 1, 2)
		5: return k * k * k * (k * (6 * k - 15) + 10)
	return k

static func key(t: float, ks: Array):
	if t <= ks[0][0]: return ks[0][1]
	for i in range(1, ks.size()):
		if t < ks[i][0]:
			return lerp(ks[i-1][1], ks[i][1], e((t - ks[i-1][0]) / (ks[i][0] - ks[i-1][0]), ks[i][2] if ks[i].size() > 2 else 1))
	return ks[-1][1]

static func bump(t: float, at: float, up: float, down: float) -> float:
	if t < at - up or t > at + down: return 0.0
	return e((t - at + up) / up, 1) if t < at else 1 - e((t - at) / down, 2)

func rate(t: float) -> float:
	for w in [[1.05,1.12,.3],[9.75,9.80,.12],[9.80,9.95,.5],[10.55,10.62,.1],[10.62,11.0,.42],[14.6,14.66,.1],[14.66,14.95,.4]]:
		if t >= w[0] and t < w[1]: return w[2]
	return 1.0

func sh(n: String, p: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://spike/%s.gdshader" % n)
	for k in p: m.set_shader_parameter(k, p[k])
	return m

func mesh(ms: Mesh, mat: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = ms; i.material_override = mat; i.position = at
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.extra_cull_margin = 40.0; add_child(i); return i

func tex(n: String) -> Texture2D:
	return ImageTexture.create_from_image(mip(Image.load_from_file(ProjectSettings.globalize_path("res://spike/%s.png" % n))))
func mip(i: Image) -> Image:
	i.generate_mipmaps(); return i

func quad(s: float, foot := .008) -> QuadMesh:
	var q := QuadMesh.new(); q.size = Vector2(s, s); q.subdivide_depth = 0; q.subdivide_width = 6
	q.subdivide_depth = 10; q.center_offset = Vector3(0, s * (.5 - foot), 0); return q

func actor(id: String, tx: Texture2D, s: float, flip: bool, foot := .008) -> void:
	var m := sh("actor", {"sprite": tx, "flip": flip, "height": s})
	var n := mesh(quad(s, foot), m)
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/sprite_shadow.gdshader")
	for k in {"sprite": tx, "use_sprite": true, "flip": flip, "shadow_reach": Vector2(-.75, .5), "shadow_color": Color(.01, 0, .04, .62), "ground_height": .03}.keys():
		sm.set_shader_parameter(k, {"sprite": tx, "use_sprite": true, "flip": flip, "shadow_reach": Vector2(-.75, .5), "shadow_color": Color(.01, 0, .04, .62), "ground_height": .03}[k])
	var sn := mesh(quad(s, foot), sm)
	sm.render_priority = -1
	actors[id] = {"n": n, "m": m, "s": s, "tex": tx, "flip": flip, "sn": sn, "sm": sm, "pos": Vector3.ZERO}

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=")
		match p[0]:
			"from": from = int(p[1])
			"to": to = int(p[1])
			"step": step = int(p[1])
			"out": folder = p[1]
			"at":
				for x in p[1].split(","): stills.append(float(x))
	seed(7)
	var env := Environment.new(); env.background_mode = Environment.BG_SKY; env.sky = Sky.new()
	sky = sh("sky", {"moon": Vector3(.745, .175, -.63)}); env.sky.sky_material = sky
	env.sky.process_mode = Sky.PROCESS_MODE_REALTIME; env.sky.radiance_size = Sky.RADIANCE_SIZE_256
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	cam = Camera3D.new(); cam.fov = 38; cam.far = 200; add_child(cam); cam.current = true
	var pm := PlaneMesh.new(); pm.size = Vector2(120, 120)
	ground = sh("ground", {"boss": Vector2(B.x, B.z), "tamer": Vector2(T.x, T.z), "front": Vector2(F.x, F.z)}); mesh(pm, ground)
	for r in [[70.0, 16.0, Color(.21,.12,.40), Color(.33,.18,.52), 3.0, .3, .5, 1.0, 0.0], [48.0, 8.0, Color(.12,.075,.26), Color(.20,.115,.36), 4.0, .25, .5, 5.0, .06], [34.0, 5.0, Color(.065,.045,.16), Color(.11,.07,.23), 5.0, .2, .38, 9.0, .22]]:
		var cy := CylinderMesh.new(); cy.top_radius = r[0]; cy.bottom_radius = r[0]; cy.height = r[1]; cy.cap_top = false; cy.cap_bottom = false; cy.radial_segments = 96
		mesh(cy, sh("ridge", {"low": r[2], "high": r[3], "freq": r[4], "base": r[5], "amp": r[6], "seed": r[7], "jag": r[8]}), Vector3(0, r[1] * .5 - .4, 0))
	scenery()
	actor("tamer", tex("tamer_idle"), 2.25, false, .02)
	for d in [["ciclo", "medusa_ciclope", 2.35], ["fio", "furetto_mascherato", 2.35], ["forte", "tartaruga_cyborg", 2.2]]:
		var md: Resource = load("res://data/monsters/%s.tres" % d[1])
		actor(d[0], md.sprite_at(2), d[2], not md.stages[2].sprite_faces_right)
	actors.tamer["arm"] = tex("tamer_order"); actors.tamer["idle"] = actors.tamer.tex
	boss()
	for id in ["fio", "boss"]:
		for k in 12:
			var a: Dictionary = actors[id]
			var gm := sh("trail", {"sprite": a.tex, "flip": a.flip, "height": a.s, "color": FIRE if id == "fio" else CORR})
			ghosts.append({"id": id, "m": gm, "n": mesh(quad(a.s), gm), "born": -9.0})
	motes = swarm(150, Color(.7, .5, 1.0)); embers = swarm(90, Color(1.0, .5, .18))
	for g in [["slash", 1], ["slash2", 1], ["star", 2], ["star2", 2], ["rays", 3], ["charge", 0], ["ring", 4], ["eyes", 0], ["shot", 4], ["feet", 0]]:
		var q := QuadMesh.new(); q.size = Vector2(2, 2); glows[g[0]] = mesh(q, sh("glow", {"kind": g[1]}))
		(glows[g[0]].material_override as ShaderMaterial).render_priority = 4
	vol = load("res://scenes/volume_effects.tscn").instantiate(); add_child(vol)
	filt = load("res://scenes/hd2d_filter.tscn").instantiate(); add_child(filt)
	var ui := CanvasLayer.new(); ui.layer = 60; add_child(ui)
	hud = load("res://spike/hud.gd").new(); hud.d = self; hud.set_anchors_preset(Control.PRESET_FULL_RECT); ui.add_child(hud)
	script_events()

func scenery() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 11
	var mid := (B + T) * .5
	for k in 70:
		var a := r.randf() * TAU; var d := r.randf_range(12.5, 27)
		var p := mid + Vector3(cos(a) * d * 1.1, 0, sin(a) * d)
		if p.z > 5.5: continue
		var pine := r.randf() < .78
		plant(("pine%d" % r.randi_range(0, 2)) if pine else ("dead%d" % r.randi_range(0, 1)), p, r.randf_range(5.0, 8.5), .035, Color(1.1, 1, 1.35).lerp(Color(1.9, 1.5, 2.8), clampf((d - 13) / 14, 0, 1)))
	for k in 230:
		var p := mid + Vector3(r.randf_range(-15, 15), 0, r.randf_range(-11, 9))
		if p.z > 3.6 and p.x < -1.0: continue
		if ((p - mid) * Vector3(.86, 0, 1.15)).length() < 7.3 and r.randf() > .06: continue
		plant("tuft%d" % r.randi_range(0, 2), p, r.randf_range(.5, .95), .07, Color(1.15, 1.1, 1.4))
	# pietre: un cerchio rotto attorno al campo, sulla stessa linea
	for k in 11:
		var a := k * TAU / 11.0 + .22
		var p := mid + Vector3(cos(a) * 9.6, 0, sin(a) * 7.2)
		if p.z > 1.0 and p.x < 4.0: continue
		plant("stone%d" % (k % 3), p, r.randf_range(1.9, 3.4), 0.0, Color(1.15, 1.1, 1.35))
	for k in 6:
		var q := QuadMesh.new(); q.size = Vector2(26, 3.4)
		fogs.append(mesh(q, sh("fog", {"seed": k * 3.7, "amount": [.55,.5,.42,.36,.28,.2][k], "color": Color(.42, .26, .72).lerp(Color(.28, .26, .58), k / 5.0)}), mid + Vector3(0, 1.25, [-13, -9.5, -7, -5.2, 5.4, 6.6][k])))

func plant(n: String, p: Vector3, h: float, sway: float, tint: Color) -> void:
	var t: Texture2D = tex(n); var q := QuadMesh.new(); q.size = Vector2(h * t.get_width() / t.get_height(), h); q.center_offset = Vector3(0, h * .5 - .03, 0); q.subdivide_depth = 5
	var m := sh("plant", {"sprite": t, "tint": tint, "sway": sway * h}); plants.append(m); var i := mesh(q, m, p); i.add_to_group("card")

func boss() -> void:
	var c: Resource = load("res://data/config/corruption.tres"); var bd: Resource = load("res://data/bosses/rampasso.tres"); var tx: Texture2D = bd.monster.sprite_at(2)
	var img := tx.get_image(); img.generate_mipmaps(); var st := Texture2DArray.new(); st.create_from_images([img]); var ey := Texture2DArray.new(); ey.create_from_images([c.eye_mask(tx)])
	var fr: bool = bd.monster.stages[2].sprite_faces_right
	actor("boss", tx, 6.0, fr)
	var m := sh("boss", {"sprites": st, "eye_masks": ey, "mirrored": -1.0 if fr else 1.0, "height": 6.0}); c.apply(m)
	actors.boss.m = m; actors.boss.n.material_override = m

func swarm(n: int, col: Color) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true
	var q := QuadMesh.new(); q.size = Vector2(.035, .035); mm.mesh = q; mm.instance_count = n
	var i := MultiMeshInstance3D.new(); i.multimesh = mm; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.albedo_color = col; i.material_override = m; i.extra_cull_margin = 50; add_child(i); return mm

func fx(n: String, at: Vector3, s: float, col: Color, secs := 0.0, d := Vector3.RIGHT) -> void:
	vol.play(load("res://data/vfx/volumes/%s.tres" % n), Vector2(at.x, at.z), s, col, secs, false, 0.0, Vector2(d.x, d.z).normalized(), 0.0)
func ringfx(n: String, at: Vector3, r: float, c: int, s: float, col: Color) -> void:
	for k in c: fx(n, at + Vector3(cos(k * TAU / c), 0, sin(k * TAU / c)) * r, s, col)
func wave(at: Vector3, col: Color, speed := 9.0, life := .8, force := 1.0) -> void: waves.append([at, col, clock, speed, life, force])
func spot(at: Vector3, col: Color, r := 5.0, life := .6, force := 1.0) -> void: spots.append([at, col, clock, r, life, force])

func script_events() -> void:
	var bf := B - dir * 1.5
	events = [
		[1.05, func(): wave(B, CORR, 13, 1.1, 1.3); fx("slam3d", B, 3.0, CORR); spot(B, CORR, 9, 1.0, 1.2)],
		[5.56, func(): wave(F, WATER, 4, .4, .6)],
		[6.0, func(): fx("dust3d", F, .7, FIRE); fx("thud3d", F, 1.1, FIRE); wave(F, FIRE, 5, .5, .8)],
		[7.98, func(): wave(F, FIRE, 5, .5, 1.0); fx("flames3d", F, 1.5, FIRE, .8)],
		[8.35, func(): fx("vortex3d", F, 1.7, FIRE, .8); spot(F, FIRE, 7, 1.0, 1.2)],
		[9.36, func(): fx("blast3d", F, 1.4, FIRE); wave(F, FIRE, 12, .6, 1.3); fx("blaze_trail3d", F, F.distance_to(bf), FIRE, .9, dir)],
		[9.75, func(): fx("hit3d", bf, 2.4, FIRE); fx("blast3d", bf, 1.9, FIRE); wave(B, FIRE, 11, .8, 1.3); spot(B, FIRE, 9, .9, 1.4)],
		[10.55, func(): fx("leap3d", B, 3.4, FIRE); fx("blast3d", bf, 2.6, FIRE); fx("hit3d", B, 3.0, FIRE); wave(B, FIRE, 14, 1.1, 1.6); spot(B, FIRE, 12, 1.3, 1.8)],
		[10.68, func(): fx("flames3d", B, 2.6, FIRE, 1.2); ringfx("flames3d", B, 3.0, 5, .9, FIRE)],
		[11.6, func(): fx("dust3d", F, .8, FIRE); fx("thud3d", F, 1.2, FIRE); wave(F, FIRE, 4, .4, .7)],
		[12.72, func(): fx("dust3d", F, .6, WATER)],
		[13.75, func(): fx("slam3d", B - dir * 1.6, 3.4, CORR); fx("crack3d", B - dir * 1.4, 4.0, CORR, 0.0, -dir); wave(B, CORR, 12, .7, 1.3); spot(B, CORR, 8, .8, 1.5)],
		[14.6, func(): fx("hit3d", F + dir * .9, 2.0, GOLD); fx("pulse3d", F, 2.6, GOLD); wave(F, GOLD, 13, 1.1, 1.8); spot(F, GOLD, 9, .9, 1.6)],
		[15.02, func(): fx("hit3d", B - dir, 3.0, GOLD); fx("slam3d", B, 2.2, GOLD); wave(B, GOLD, 9, .8, 1.2); spot(B, GOLD, 8, .8, 1.2)],
	]
	for k in 5:
		var at := B.lerp(F, .2 + .14 * k)
		events.append([13.78 + (.2 + .14 * k) * .82, func(): fx("rock_spike3d", at, 1.0, CORR); fx("thud3d", at, 1.3, CORR)])
	events.sort_custom(func(a, b): return a[0] < b[0])

func hop(t: float, t0: float, t1: float, a: Vector3, b: Vector3, h: float) -> Vector3:
	var k := clampf((t - t0) / (t1 - t0), 0, 1)
	return a.lerp(b, e(k, 1)) + Vector3.UP * h * 4 * k * (1 - k)

func pose(id: String, t: float) -> Dictionary:
	var p := {"at": Vector3.ZERO, "sq": Vector2.ONE, "lean": 0.0, "key": Color.BLACK, "rot": 0.0, "breath": .022 * sin(t * 2.6 + hash(id) % 7), "a": 1.0}
	var bf := B - dir * 1.7
	match id:
		"ciclo":
			p.at = hop(t, 5.55, 6.0, F, SA, .8); p.at.y += .16 + .11 * sin(t * 2.1); p.lean = .035 * sin(t * 1.6)
			var k: float = bump(t, 5.55, .12, .1) + bump(t, 6.0, .02, .25); p.sq = Vector2(1 + .16 * k, 1 - .2 * k)
			p.key = WATER * (.22 if t > 3.0 and t < 5.5 else 0.0)
		"fio":
			p.at = hop(t, 5.6, 6.02, SA, F, 1.5)
			var k: float = bump(t, 5.58, .16, .06) + bump(t, 6.02, .02, .28)
			p.sq = Vector2(1 + .2 * k, 1 - .26 * k); p.lean = .16 * bump(t, 5.8, .2, .25)
			var c: float = key(t, [[8.0, 0.0], [8.3, 1.0, 2], [9.33, 1.0], [9.36, 0.0]])
			p.sq *= Vector2(1 + .14 * c, 1 - .22 * c); p.lean -= .17 * c
			p.at += -dir * .35 * c + (Vector3(sin(t * 91), 0, cos(t * 77)) * .022 * c)
			if t > 9.35 and t < 9.75:
				p.at = F.lerp(bf + Vector3.UP * .7, e((t - 9.35) / .4, 3)); p.sq = Vector2(1.42, .74); p.lean = .28
			elif t >= 9.75 and t < 10.55:
				p.at = key(t, [[9.75, bf + Vector3.UP * .7], [10.22, B - dir * 1.2 + Vector3.UP * 5.6, 2], [10.34, B - dir * 1.1 + Vector3.UP * 5.7, 0], [10.55, bf + Vector3.UP * .5, 3]])
				p.rot = key(t, [[9.8, 0.0], [10.3, TAU, 1]]); p.sq = Vector2(1, 1) if t < 10.34 else Vector2(.78, 1.36)
			elif t >= 10.55 and t < 11.6:
				p.at = key(t, [[10.55, bf + Vector3.UP * .5], [10.7, bf - dir * .5, 2], [11.08, bf - dir * .6, 0]]) if t < 11.08 else hop(t, 11.08, 11.6, bf - dir * .6, F, 2.3)
				p.rot = key(t, [[11.1, 0.0], [11.5, TAU, 1]]); p.sq = Vector2(1.2, .8) if t < 10.7 else Vector2.ONE
			var l: float = bump(t, 11.62, .02, .3); p.sq *= Vector2(1 + .24 * l, 1 - .3 * l)
			if t > 12.35: p.at = hop(t, 12.35, 12.75, F, T + dir * 1.3 - side * .2, .9)
			p.key = FIRE * (key(t, [[6.0, 0.0], [6.1, .7], [6.5, .22], [8.0, .22], [8.4, .9], [11.2, .9], [11.8, .15], [12.6, 0.0]]) + bump(t, 14.65, .05, .5) * .3)
		"forte":
			p.at = hop(t, 12.4, 12.8, SB, SB + dir * 2.0 - side * .3, .35); p.lean = .02 * sin(t * 1.3 + 1)
			var k: float = bump(t, 1.2, .1, .4) + bump(t, 14.62, .03, .4); p.sq = Vector2(1 + .06 * k, 1 - .09 * k); p.at -= dir * .2 * k
			p.key = FIRE * bump(t, 8.6, .4, .9) * .35 + GOLD * bump(t, 14.62, .03, .5) * .7
		"tamer":
			p.at = T if t < 12.3 else hop(t, 12.32, 12.72, T, F, .25)
			var k: float = bump(t, 7.72, .14, .3); p.sq = Vector2(1 - .05 * k, 1 + .05 * k); p.lean = .1 * bump(t, 7.8, .12, .7) + .12 * bump(t, 12.5, .2, .25)
			var g: float = key(t, [[13.2, 0.0], [13.8, 1.0], [14.55, 1.0], [14.6, 0.0]]); p.sq *= Vector2(1 + .05 * g, 1 - .08 * g); p.lean += .05 * g + .14 * bump(t, 14.62, .03, .5)
			p.at -= dir * .45 * bump(t, 14.72, .1, .6)
			p.key = FIRE * bump(t, 8.6, .5, .9) * .4 + GOLD * bump(t, 14.61, .02, .7) + CORR * key(t, [[13.8, 0.0], [14.58, .5], [14.6, 0.0]])
		"boss":
			p.at = B; p.breath = .02 * sin(t * 1.5); p.lean = .012 * sin(t * .8)
			var r: float = key(t, [[.6, 0.0], [1.0, -1.0, 1], [1.1, 1.4, 2], [1.9, .9], [2.5, 0.0]]); p.sq = Vector2(1 - .07 * r, 1 + .10 * r); p.lean += -.05 * r + (sin(t * 70) * .012 if t > 1.05 and t < 1.9 else 0.0)
			var h: float = bump(t, 9.78, .03, .5) + 1.7 * bump(t, 10.6, .05, .75); p.lean += .13 * h; p.at += dir * .55 * h; p.sq *= Vector2(1 + .07 * h, 1 - .10 * h)
			var u: float = key(t, [[12.9, 0.0], [13.5, 1.0, 1], [13.62, 1.05, 0], [13.75, -1.2, 3], [14.1, -.8], [14.6, -.5]]) if t < 14.6 else key(t, [[14.6, -.5], [15.0, 0.0]])
			p.sq *= Vector2(1 - .09 * u, 1 + .15 * u); p.lean += .12 * u; p.at -= dir * 1.1 * maxf(-u, 0.0)
			var q: float = bump(t, 15.05, .06, 1.2); p.lean += .2 * q; p.at += dir * .8 * q
			p.key = FIRE * (bump(t, 9.78, .03, .5) + 1.2 * bump(t, 10.6, .05, 1.1)) + GOLD * bump(t, 15.05, .05, .6) * .9
	return p

func shake(t: float) -> float:
	return .16 * bump(t, 1.08, .03, .8) + .05 * bump(t, 6.02, .02, .2) + .035 * key(t, [[8.0, 0.0], [8.7, 1.0], [8.75, 0.0]]) + .16 * bump(t, 9.76, .01, .35) + .30 * bump(t, 10.56, .01, .7) + .17 * bump(t, 13.76, .01, .4) + .22 * bump(t, 14.61, .01, .5)

func camera(t: float) -> void:
	var h := B + Vector3(0, 4.35, 0)
	var eye: Vector3; var look: Vector3; var fov := 38.0; var roll := 0.0
	var we := Vector3(-7.9, 2.75, 9.6); var wl := Vector3(-.55, 1.75, -.2)     # la scelta
	var de := Vector3(-6.4, 1.5, 8.7); var dl := Vector3(.5, 1.9, -.6)      # la difesa
	var se := Vector3(-3.6, 1.25, 6.9)
	if t < 8.75:
		eye = key(t, [[0.0, h + Vector3(-2.9, -.3, 3.6)], [1.0, h + Vector3(-3.3, -1.1, 4.3), 0], [1.3, h + Vector3(-4.6, -2.7, 6.2), 2], [1.75, h + Vector3(-5.0, -2.8, 6.6), 0], [3.1, we, 5], [7.72, we], [8.7, F + Vector3(-1.9, .75, 5.0), 1]])
		look = key(t, [[0.0, h + Vector3(-.9, .1, 0)], [1.0, h + Vector3(-.8, -.4, 0)], [1.3, h + Vector3(-.7, -.9, 0), 2], [1.75, h + Vector3(-.9, -1.0, 0)], [3.1, wl, 5], [7.72, wl], [8.7, F + Vector3(.75, 1.15, 0), 1]])
		roll = key(t, [[0.0, -5.0], [1.0, -3.5], [1.9, 3.0], [3.1, 0.0], [7.72, 0.0], [8.7, -5.0]])
		var c: float = key(t, [[2.9, 0.0], [3.6, 1.0], [7.6, 1.0], [7.9, 0.0]])
		eye += c * Vector3(.75 * sin((t - 3.0) * .7), .13 * sin(t * .9), .2 * sin(t * .5)); roll += c * .5 * sin(t * .7)
		var s: float = bump(t, 5.8, .35, .7); eye += Vector3(1.4, -.7, -1.7) * s; look += Vector3(-1.0, -.1, .3) * s; roll -= 2.4 * s
	elif t < 12.3:
		var bf := B - dir * 1.4
		eye = key(t, [[9.35, F + Vector3(-1.1, .9, 7.4)], [9.75, bf + Vector3(-1.9, .7, 7.2), 3], [10.0, bf + Vector3(-1.4, .55, 7.5), 2], [10.34, bf + Vector3(-1.8, .8, 9.0), 1], [10.56, bf + Vector3(-1.5, .6, 7.9), 3], [11.05, bf + Vector3(-2.8, 1.3, 9.7), 1], [11.75, we + Vector3(.7, -.4, .1), 5], [12.3, we + Vector3(.5, -.4, 0)]])
		look = key(t, [[9.35, F + Vector3(1.2, 1.2, 0)], [9.75, bf + Vector3(.3, 1.8, 0), 3], [10.34, bf + Vector3(.4, 3.5, 0), 1], [10.56, bf + Vector3(.3, 1.9, 0), 3], [11.05, bf + Vector3(-.4, 2.2, 0)], [11.75, wl, 5], [12.3, wl]])
		roll = key(t, [[9.35, 3.0], [9.75, -6.0, 3], [10.34, 5.0], [10.56, -7.0, 3], [11.05, -2.0], [11.75, 0.0]]); fov = key(t, [[9.35, 52.0], [9.75, 44.0], [10.34, 46.0], [10.56, 38.0], [11.7, 38.0]])
	else:
		eye = key(t, [[12.3, we + Vector3(.5, -.4, 0)], [13.0, de, 5], [14.6, de + Vector3(.35, -.05, -.5), 0], [14.64, de + Vector3(.1, 0, .1), 2], [15.3, we + Vector3(1.0, -.6, -.4), 1], [16.6, we + Vector3(.7, -.4, 0)]])
		look = key(t, [[12.3, wl], [13.0, dl, 5], [14.6, dl], [15.3, wl], [16.6, wl]]); roll = key(t, [[12.3, 0.0], [13.0, 3.0], [14.6, 3.0], [14.66, -3.0, 2], [15.4, 0.0]]); fov = key(t, [[12.3, 38.0], [13.0, 42.0], [14.6, 41.0], [14.65, 46.0, 2], [15.3, 38.0]])
	var k := shake(t); eye += Vector3(sin(frame * 2.7), cos(frame * 3.9), sin(frame * 1.9)) * k; look += Vector3(cos(frame * 3.3), sin(frame * 4.7), 0) * k * .8
	cam.fov = fov; cam.look_at_from_position(eye, look); cam.rotate_object_local(Vector3.BACK, deg_to_rad(roll))
	var z := (eye - look).normalized(); var yaw := rad_to_deg(atan2(z.x, z.z)); var tilt := rad_to_deg(asin(z.y))
	card = CameraConfig.sprite_basis(clampf(tilt * .6, 0, 20), yaw)
	vol.on_camera_tilt_changed(maxf(tilt, 4)); vol.on_camera_turn_changed(yaw)
	for a in actors.values():
		a.sm.set_shader_parameter("view_tilt", Vector2(sin(deg_to_rad(clampf(tilt * .6, 0, 20))), cos(deg_to_rad(clampf(tilt * .6, 0, 20))))); a.sm.set_shader_parameter("view_turn", Vector2(sin(deg_to_rad(yaw)), cos(deg_to_rad(yaw))))
	for n in get_tree().get_nodes_in_group("card"): n.basis = Basis(Vector3.UP, deg_to_rad(yaw))
	for f in fogs: f.basis = Basis(Vector3.UP, deg_to_rad(yaw * .6))

func glow(n: String, at: Vector3, size: float, col: Color, amount: float, t := 0.0, spin := 0.0) -> void:
	var g: MeshInstance3D = glows[n]; g.visible = amount > .01
	if not g.visible: return
	g.global_transform = Transform3D(cam.global_basis.scaled_local(Vector3.ONE * size), at + cam.global_basis.z * .6)
	var m: ShaderMaterial = g.material_override; m.set_shader_parameter("color", col); m.set_shader_parameter("amount", amount); m.set_shader_parameter("t", t); m.set_shader_parameter("spin", spin)

func act(t: float) -> void:
	camera(t)
	for id in actors:
		var a: Dictionary = actors[id]; var p := pose(id, t); a.pos = p.at
		if id == "tamer":
			var tx: Texture2D = a.arm if (t > 7.72 and t < 9.3) or t > 13.3 and t < 15.6 else a.idle
			a.m.set_shader_parameter("sprite", tx); a.sm.set_shader_parameter("sprite", tx)
		var b := card
		if absf(p.rot) > .01: b = card * Basis(Vector3.BACK, -p.rot)
		var c: Vector3 = p.at
		if absf(p.rot) > .01: c += card * Vector3(0, a.s * .42, 0) - b * Vector3(0, a.s * .42, 0)
		a.n.transform = Transform3D(b, c); a.sn.transform = Transform3D(b, c)
		for k in [["squash", p.sq], ["lean", p.lean], ["breath", p.breath], ["key_color", p.key]]: a.m.set_shader_parameter(k[0], k[1])
		var idle_dim: float = 1.0
		if id in ["ciclo", "fio", "forte"]:
			var on: bool = (id == "ciclo" and t < 5.7) or (id == "fio" and t > 5.7 and t < 12.4); idle_dim = 1.0 if on else .62
			a.m.set_shader_parameter("night", Color(.62, .60, .92) * idle_dim)
			a.m.set_shader_parameter("rim_color", Color(.72, .45, 1.0) if not on else (Color(.55, .75, 1) if id == "ciclo" else Color(1, .7, .4)))
	var bm: ShaderMaterial = actors.boss.m; bm.set_shader_parameter("anim_time", t)
	bm.set_shader_parameter("flash", .85 * bump(t, 9.80, .01, .06) + 1.0 * bump(t, 10.62, .01, .08) + .7 * bump(t, 15.03, .01, .08))
	var eyes: float = bump(t, .75, .35, 1.0) + key(t, [[13.0, 0.0], [13.5, 1.0], [13.8, 1.0], [14.3, .2]]); bm.set_shader_parameter("eyes_up", eyes)
	# scie
	var fast := (t > 9.36 and t < 9.78) or (t > 9.8 and t < 10.55) or (t > 11.1 and t < 11.55) or (t > 5.62 and t < 5.98)
	if fast and t >= ghost_next: ghost_add("fio", t); ghost_next = t + .028
	if (t > 13.55 and t < 13.85) and t >= ghost_next: ghost_add("boss", t); ghost_next = t + .04
	for g in ghosts:
		var age: float = (t - g.born) / .26; g.n.visible = age >= 0 and age < 1
		if g.n.visible: g.m.set_shader_parameter("alpha", .5 * (1 - age))
	# terreno
	var w: PackedVector4Array = []; var wc: PackedColorArray = []; var s: PackedVector4Array = []; var sc: PackedColorArray = []
	waves = waves.filter(func(x): return t - x[2] < x[4]); spots = spots.filter(func(x): return t - x[2] < x[4])
	for k in 4:
		if k < waves.size(): var x: Array = waves[-1 - k]; var g: float = (t - x[2]); w.append(Vector4(x[0].x, x[0].z, x[3] * g * (1 - .35 * g / x[4]), x[5] * pow(1 - g / x[4], 1.5))); wc.append(x[1])
		else: w.append(Vector4.ZERO); wc.append(Color.BLACK)
		if k < spots.size(): var x: Array = spots[-1 - k]; s.append(Vector4(x[0].x, x[0].z, x[3], x[5] * pow(1 - (t - x[2]) / x[4], 1.4))); sc.append(x[1])
		else: s.append(Vector4(0, 0, 1, 0)); sc.append(Color.BLACK)
	# la luce che la fiamma porta con se'
	if t > 8.0 and t < 11.6: s[3] = Vector4(actors.fio.pos.x, actors.fio.pos.z, 4.5, 1.1); sc[3] = FIRE
	var who: Color = WATER if t < 5.75 else (FIRE if t < 12.45 else GOLD)
	var gp := {"t": t, "wave": w, "wave_color": wc, "spot": s, "spot_color": sc, "mark_color": who, "mark": key(t, [[2.6, 0.0], [3.2, 1.0], [9.36, 1.0], [9.5, .3], [11.5, .3], [11.7, 1.0]]),
		"thread_color": who, "thread": key(t, [[3.0, 0.0], [3.4, 1.0, 2], [5.6, 1.0], [5.75, 0.0], [6.0, 0.0], [6.3, 1.0, 2]]), "thread_on": key(t, [[3.0, 0.0], [3.05, .4], [5.5, .4], [5.7, 0.0], [6.0, 0.0], [6.05, .4], [7.72, .4], [7.85, 1.6], [8.7, 1.1], [9.36, 0.0]]),
		"crack_to": Vector2(F.x, F.z), "crack": key(t, [[13.74, -.01], [13.76, .05], [14.6, 1.0, 0]]) if t < 15.9 else -1.0, "crack_color": CORR.lerp(GOLD, key(t, [[14.6, 0.0], [14.66, 1.0]])) * key(t, [[14.7, 1.0], [15.9, 0.0]]),
		"dim": key(t, [[7.9, 0.0], [8.5, .75], [9.36, .55], [10.5, .55], [11.3, 0.0], [12.9, 0.0], [13.6, .35], [14.6, .35], [15.0, 0.0]]), "corruption": key(t, [[0.0, .6], [1.05, .6], [1.6, 1.0, 2], [13.0, 1.0], [13.7, 1.15], [14.7, 1.15], [15.4, .9]])}
	for k in gp: ground.set_shader_parameter(k, gp[k])
	sky.set_shader_parameter("t", t); sky.set_shader_parameter("red", bump(t, 10.6, .3, .8) * .7 + key(t, [[12.9, 0.0], [13.6, .8], [14.6, .8], [14.8, 0.0]]))
	var gust: float = bump(t, 1.1, .05, .9) + bump(t, 9.6, .2, .6) + bump(t, 10.6, .04, .9) + bump(t, 14.65, .04, .7)
	var kc: Color = FIRE * (.9 * bump(t, 10.6, .05, .9)) + GOLD * bump(t, 14.62, .02, .6) * .7
	for m in plants: m.set_shader_parameter("t", t); m.set_shader_parameter("gust", gust); m.set_shader_parameter("key_color", kc)
	for f in fogs: f.material_override.set_shader_parameter("t", t * 1.4)
	# pulviscolo e braci: posti calcolati, sempre gli stessi
	for k in motes.instance_count:
		var a := fmod(k * .618034, 1.0); var b2 := fmod(k * .754877, 1.0); var c2 := fmod(k * .569840, 1.0)
		var life := fmod(t * (.10 + .08 * a) + b2, 1.0); var near := k % 3 == 0
		var o := (B + Vector3((a - .5) * 7, 0, (c2 - .5) * 6)) if near else Vector3((a - .5) * 24, 0, (c2 - .5) * 16)
		motes.set_instance_transform(k, Transform3D(card.scaled(Vector3.ONE * (.6 + 1.2 * c2)), o + Vector3(sin(t * .7 + k) * .4, life * 4.6, cos(t * .5 + k) * .3)))
		motes.set_instance_color(k, Color(1, .8, 1, sin(life * PI) * (.8 if near else .4) * clampf((cam.position.distance_to(motes.get_instance_transform(k).origin) - 4.0) / 3.0, 0, 1)))
	var ch: float = key(t, [[8.0, 0.0], [8.25, 1.0], [8.75, 1.0], [9.36, 0.0]]); var bu: float = key(t, [[10.55, 0.0], [10.56, 1.0], [11.0, 1.0], [12.2, 0.0]])
	for k in embers.instance_count:
		var a := fmod(k * .618034, 1.0); var b2 := fmod(k * .754877, 1.0); var c2 := fmod(k * .569840, 1.0); var an := a * TAU
		if t < 9.5:   # le braci vengono risucchiate
			var life := fmod(t * 1.7 + b2, 1.0); var rr := 3.4 * (1 - life) * (.5 + c2 * .5)
			embers.set_instance_transform(k, Transform3D(card.scaled(Vector3.ONE * (1.6 - life)), F + Vector3(cos(an + life * 2) * rr, .9 + (c2 - .4) * 2.4 * (1 - life), sin(an + life * 2) * rr))); embers.set_instance_color(k, Color(1, 1, 1, ch * life))
		else:         # dopo il colpo piovono
			var g := maxf(t - 10.55, 0); var v := Vector3(cos(an) * (1.5 + 4 * c2), 3 + 6 * b2, sin(an) * (1.5 + 3 * c2)); var q := B + Vector3(0, 1.4, 0) + v * (1 - exp(-1.6 * g)) / 1.6 + Vector3(sin(t * 3 + k) * .2, -1.1 * g * g, 0)
			q.y = maxf(q.y, .05); embers.set_instance_transform(k, Transform3D(card.scaled(Vector3.ONE * (1.1 + c2)), q)); embers.set_instance_color(k, Color(1, 1, 1, bu * (.5 + .5 * sin(t * 20 + k))))
	# bagliori
	var up := Vector3.UP
	glow("eyes", B + up * 4.2 - dir * .9, 2.6, Color(1, .08, .05), eyes * .55)
	glow("charge", actors.fio.pos + up, 3.4, FIRE, maxf(ch * .55, .5 * float(t > 9.36 and t < 11.1)))
	glow("slash", B + up * 1.9 - dir * .7, 2.9, Color(1, .62, .25), float(t >= 9.75 and t < 10.0), (t - 9.75) / .25 * .95 + .05, .5)
	glow("slash2", B + up * 2.3 - dir * .7, 4.0, Color(1, .5, .2), float(t >= 10.53 and t < 10.86), (t - 10.53) / .33 * .95 + .05, -1.9)
	glow("star", B + up * 1.9 - dir * 1.0, 2.2 + 3 * (t - 9.75), FIRE, 1.3 * bump(t, 9.77, .015, .12), 0, .3)
	glow("star2", B + up * 2.1 - dir * .9, 4.2 + 3 * (t - 10.55), FIRE, .9 * bump(t, 10.57, .015, .16), 0, -.2)
	glow("rays", B + up * 2.1 - dir * .8, 6.5, Color(1, .75, .45), bump(t, 10.6, .04, .4), clampf((t - 10.55) / .4, 0, 1))
	glow("ring", B + up * 2.0 - dir * .6, 5.2, Color(1, .6, .3), float(t >= 10.56 and t < 11.0), clampf((t - 10.56) / .44, 0, 1))
	glow("shot", F + up * 1.2, 4.6, GOLD, float(t >= 14.6 and t < 15.0), clampf((t - 14.6) / .4, 0, 1))
	glow("feet", F + up * 1.25 + dir * .7, 2.6, Color(1, .93, .7), .9 * bump(t, 14.61, .01, .16))
	hud.t = t; hud.queue_redraw()

func ghost_add(id: String, t: float) -> void:
	var best: Dictionary = {}
	for g in ghosts:
		if g.id == id and (best.is_empty() or g.born < best.born): best = g
	best.born = t; best.n.transform = actors[id].n.transform; best.n.position -= card.z * .06
	for k in ["squash", "lean"]: best.m.set_shader_parameter(k, actors[id].m.get_shader_parameter(k))

func _process(_delta: float) -> void:
	var r := rate(clock); vol.on_sim_speed_changed(r); clock += r / 30.0; frame += 1
	while fired < events.size() and events[fired][0] <= clock: events[fired][1].call(); fired += 1
	act(clock)
	if clock > 9.75 and clock < 9.785 or clock > 10.55 and clock < 10.565: filt._impact_left = .05; filt._impact_color = FIRE
	if clock > 14.6 and clock < 14.612: filt._impact_left = .05; filt._impact_color = GOLD
	var want := false
	if stills.size() > 0: want = clock >= stills[0]
	else: want = frame >= from and frame < to and frame % step == 0
	RenderingServer.render_loop_enabled = want or frame < 3 or (stills.size() > 0 and clock > stills[0] - .1) or (stills.is_empty() and frame + 1 >= from and (frame + 1) % step == 0)
	var shot := frame
	if want:
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		if stills.size() > 0:
			im.save_png("%s/s_%05.2f.png" % [folder, stills[0]])
			stills.remove_at(0)
			if stills.is_empty():
				get_tree().quit()
		else:
			im.save_jpg("%s/%04d.jpg" % [folder, shot / step], .95)
	if clock > 16.5 or frame >= to: get_tree().quit()
