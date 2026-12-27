extends SceneTree
# Prova usa e getta: le scene dei menu, per i bozzetti.
const OUT := "/tmp/claude-0/s/199750628405/scratchpad/menu/"
var cfg: DuelStageConfig
var scenery: DuelScenery
var cam: Camera3D
var bodies: Array[Node] = []

func _initialize() -> void:
	go.call_deferred()

func shot(at: Vector3, dist: float, tilt: float, turn: float, fov: float, name: String) -> void:
	var s := DuelShot.new()
	s.look_at = at; s.distance = dist; s.tilt = tilt; s.turn = turn; s.fov = fov
	cam.fov = fov
	cam.global_transform = Transform3D(s.view(), s.eye())
	for b: Node in bodies:
		if b is DuelFigure: b.face(maxf(tilt, 0.0), turn)
	scenery.face(turn)
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")

func clear() -> void:
	for b: Node in bodies: b.queue_free()
	bodies.clear()

func mob(tex: String, h: float, at: Vector3, flip := false, tint := Color.WHITE) -> DuelFigure:
	var f := DuelFigure.new()
	root.add_child(f)
	f.setup(load("res://art/sprites/%s.png" % tex), h, at, flip, cfg)
	f.set_tint(tint)
	bodies.append(f)
	return f

func tamer(c: String, at: Vector3, way: Vector2) -> DuelTamer:
	var t := DuelTamer.new()
	root.add_child(t)
	t.dress(load("res://data/classes/%s.tres" % c), 2.25, at, cfg)
	t.model().face_now(way)
	bodies.append(t)
	return t

func go() -> void:
	root.size = Vector2i(1920, 1080)
	cfg = (load("res://data/config/duel_stage.tres") as DuelStageConfig).duplicate()
	var which := OS.get_cmdline_user_args()[0]
	scenery = DuelScenery.new()
	root.add_child(scenery)
	scenery.build(cfg)
	for m in scenery._lit: 
		if m.shader.resource_path.contains("ground"): calm(m)
	cam = Camera3D.new(); root.add_child(cam); cam.current = true
	root.add_child(load("res://scenes/hd2d_filter.tscn").instantiate())
	await process_frame
	call(which)

func pause() -> void:
	var t := tamer("tactician" if ResourceLoader.exists("res://data/classes/tactician.tres") else CLS[1], Vector3(-1, 0, 0), Vector2(-0.35, 1))
	for k in 3:
		clear(); t = tamer(CLS[k], Vector3(-1, 0, 0), Vector2(-0.5, 1))
		await shot(Vector3(-0.3, 1.6, 0), 3.4, -6, -30, 42, "pause_%d" % k)
	await shot(Vector3(-0.3, 1.55, 0), 3.4, -8, -62, 42, "pause_turn")
	quit()

var CLS: Array = []
func _init() -> void:
	for f in DirAccess.get_files_at("res://data/classes"): CLS.append(f.trim_suffix(".tres"))

func fire(at: Vector3) -> void:
	var img: Image = (load("res://art/vfx/flame3d_tongue.png") as Texture2D).get_image()
	img.decompress()
	img.save_png(OUT + "flame_sheet.png")
	scenery.set_lights([Vector3(at.x, at.z, 9.0)], [Vector3(2.6, 1.15, 0.35)])
	for b: Node in bodies:
		if b is DuelFigure: b.take_lights([Vector3(at.x, at.z, 9.0)], [Vector3(1.5, 0.62, 0.2)])


func calm(m: ShaderMaterial) -> void:
	var sh := Shader.new()
	var c: String = m.shader.code
	c = c.replace("vec2 middle = (boss + tamer) * 0.5;", "vec2 middle = vec2(0.0);")
	var a := c.find("	// La corruzione attorno al boss.")
	var b := c.find("	color += light_at(p)")
	c = c.substr(0, a) + c.substr(b)
	sh.code = c
	m.shader = sh

func flames(at: Vector3) -> void:
	var tex: Texture2D = ImageTexture.create_from_image(Image.load_from_file(OUT + "flame_color.png"))
	for f in [[0.0, 0.0, 1.9, 9], [-0.38, 0.12, 1.3, 14], [0.4, 0.1, 1.45, 19], [0.12, 0.25, 1.0, 22]]:
		var q := Sprite3D.new()
		q.texture = tex; q.hframes = 38; q.frame = f[3]
		q.pixel_size = f[2] / 34.0
		q.shaded = false; q.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		q.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		q.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		q.position = at + Vector3(f[0], f[2] * 0.42 + 0.12, f[1])
		root.add_child(q)
	for k in 7:
		var l := MeshInstance3D.new()
		var c := CylinderMesh.new(); c.top_radius = 0.07; c.bottom_radius = 0.09; c.height = 1.25; c.radial_segments = 6
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.16, 0.08, 0.07) if k % 2 else Color(0.30, 0.13, 0.07)
		c.material = m; l.mesh = c; root.add_child(l)
		var a := k * TAU / 7.0
		l.position = at + Vector3(cos(a) * 0.4, 0.13, sin(a) * 0.4)
		l.rotation = Vector3(deg_to_rad(76), -a + PI / 2, 0)

func camp() -> void:
	tamer("specialista", Vector3(-2.75, 0, -2.6), Vector2(1, 0.9))
	mob("furetto_mascherato_3", 2.5, Vector3(-1.2, 0, 1.9), true)
	mob("medusa_ciclope_2", 2.4, Vector3(3.3, 0, -0.5), false)
	mob("talpa_geode_2", 2.3, Vector3(2.0, 0, -3.2), false)
	var far := mob("lemure_1", 1.7, Vector3(0.1, 0, -5.4), true)
	flames(Vector3(1.15, 0, -0.2))
	var at := Vector3(1.15, -0.2, 7.5)
	scenery.set_lights([at, at], [Vector3(2.4, 0.95, 0.25), Vector3(0.5, 0.2, 0.05)])
	for b: Node in bodies:
		b.take_lights([at], [Vector3(0.85, 0.36, 0.08)])
	far.paint(&"night", Color(0.3, 0.28, 0.55)); far.set_tint(Color(0.45, 0.42, 0.7))
	await shot(Vector3(2.35, 1.15, 1.0), 8.2, 8, -20, 42, "camp_c")
	quit()

func roster() -> void:
	var n := ["talpa_geode_1", "lumaca_felce_1", "colibri_vortice_1", "furetto_mascherato_1", "medusa_ciclope_1", "lemure_1", "tartaruga_cyborg_1", "tasso_occhi_1"]
	scenery.set_rage(1.0, 0.01)
	await shot(Vector3(0, 2.0, 0), 11.5, -4.0, -46, 40, "roster_bg")
	for node in scenery.find_children("*", "GeometryInstance3D", true, false):
		if scenery._plant_materials.has(node.material_override): node.visible = false
	scenery.set_rage(0.0, 0.01)
	await shot(Vector3(7.45, 2.6, -6.3), 9.0, -13.0, -49.8, 19, "moon_c")
	bare()
	var view := CameraConfig.sprite_basis(0.0, -46.0)
	for k in 8:
		clear()
		var on: bool = k == 3
		var f := mob(n[k], 3.3 if on else 2.15, Vector3.ZERO, false, Color.WHITE)
		f._shadow.visible = false
		if not on:
			f.paint(&"night", Color(0, 0, 0)); 
		f.paint(&"rim_color", Color(1.6, 0.42, 0.16) if not on else Color(1.0, 0.72, 0.4))
		f.paint(&"rim_from", Vector2(0.5, -1.0))
		await shot(Vector3(0, 1.6, 0), 8, 0, -46, 26, "one_%d" % k)
	quit()

func bare() -> void:
	scenery.visible = false
	for w in root.find_children("*", "WorldEnvironment", true, false): w.environment = null
	for w in scenery.get_children():
		if w is WorldEnvironment: w.environment = null
	for w in root.get_children():
		if w is CanvasLayer: w.queue_free()
	root.transparent_bg = true

func relic() -> void:
	bare()
	for f in DirAccess.get_files_at("res://data/zones_spike"):
		if not f.begins_with("relic_"): continue
		clear()
		var r := RelicModel.new(); root.add_child(r); bodies.append(r)
		r.wear(load("res://data/zones_spike/" + f)); r.hold(20)
		await shot(Vector3(0, 0.0, 0), 4.0, 4, -5, 22, "hang_" + f.trim_prefix("relic_").trim_suffix(".tres"))
	quit()

func ribbon() -> void:
	bare()
	for k in ["cacciatore", "stratega", "specialista"]:
		clear()
		var t := tamer(k, Vector3(0, 0, 0), Vector2(0.25, 1))
		t.model().feet_light().visible = false
		await shot(Vector3(0.0, 1.62, 0), 3.0, -5, 0, 36, "body_" + k)
	clear()
	quit()

const CLOTH := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D ink : source_color, filter_linear_mipmap;
uniform float lit = 1.0;
uniform float dyed = 2.0;
uniform float seed = 0.0;
uniform float len = 2.0;
uniform float wide = 0.3;
varying vec3 n;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453); }
float v(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
void vertex() { n = NORMAL; }
void fragment() {
	vec2 m = UV * vec2(len, wide);
	vec2 px = floor(m * 110.0) / 110.0;
	float edge = min(UV.y, 1.0 - UV.y) * wide;
	if (edge < 0.012 * v(vec2(px.x * 22.0, step(0.5, UV.y) * 9.0)) ) discard;
	float thread = h(vec2(floor(UV.y * wide * 85.0), 3.0));
	if (UV.x > 1.0 - (0.012 + 0.05 * thread * thread)) discard;
	vec3 nn = normalize(n);
	float light = dot(nn, normalize(vec3(-0.35, 0.75, 0.6)));
	light = light * 0.75 + (v(px * 9.0) - 0.5) * 0.35 + (v(px * 34.0) - 0.5) * 0.18;
	float dither = (mod(floor(m.x * 110.0) + floor(m.y * 110.0), 2.0) - 0.5) * 0.16;
	light += dither;
	vec3 c = light < 0.18 ? vec3(0.27, 0.115, 0.03) : light < 0.40 ? vec3(0.50, 0.235, 0.05) : light < 0.68 ? vec3(0.78, 0.40, 0.065) : vec3(0.93, 0.55, 0.12);
	float band = step(0.93, UV.x) * step(UV.x, 0.94) + step(0.952, UV.x) * step(UV.x, 0.958);
	c = mix(c, vec3(0.16, 0.06, 0.05), band * 0.8);
	float d = step(UV.x + (v(px * 40.0) - 0.5) * 0.012, dyed);
	vec3 raw = mix(vec3(0.10, 0.075, 0.10), vec3(0.24, 0.19, 0.22), smoothstep(0.1, 0.9, light));
	c = mix(raw, c, d);
	c *= lit;
	vec4 t = texture(ink, UV);
	c = mix(c, t.rgb, t.a * (0.93 + 0.07 * v(px * 60.0)));
	ALBEDO = c;
}
"""

func word(rows: Array, fonts: Array) -> Texture2D:
	var board := SubViewport.new()
	board.size = Vector2i(2400, 330); board.transparent_bg = true
	board.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(board)
	for r: Array in rows:
		var l := Label.new()
		l.text = r[0]
		l.add_theme_font_override("font", fonts[r[4]])
		l.add_theme_font_size_override("font_size", r[2])
		l.add_theme_color_override("font_color", r[3])
		l.size = Vector2(1500, 330)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = Vector2(r[1], r[5] if r.size() > 5 else 0)
		board.add_child(l)
	return board.get_texture()

func strip(from: Vector3, angle: float, long: float, w0: float, w1: float, seed: float, tex: Texture2D, lit: float, dyed: float, calm_: float, bend := 0.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var last := from
	var way := Vector3(cos(angle), sin(angle), 0)
	var N := 160
	for k in N + 1:
		var u := float(k) / N
		var a := angle + bend * u + 0.17 * calm_ * sin(u * 6.6 + seed) * smoothstep(0.0, 0.25, u)
		var z := 0.13 * calm_ * cos(u * 12.0 + seed * 1.7) + 0.06 * calm_ * cos(u * 23.0 + seed)
		way = Vector3(cos(a), sin(a), z * 2.4).normalized()
		var tw := 0.55 * calm_ * sin(u * 9.0 + seed * 2.3)
		var side := Vector3(-sin(a), cos(a), 0).rotated(way, tw)
		var w := lerpf(w0, w1, smoothstep(0.0, 0.35, u))
		var nn := way.cross(side).normalized()
		if nn.z < 0: nn = -nn
		for e in [1.0, -1.0]:
			st.set_normal(nn); st.set_uv(Vector2(u, 0.0 if e > 0 else 1.0))
			st.add_vertex(last + side * w * 0.5 * e)
		last += way * long / N
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	var sh := Shader.new(); sh.code = CLOTH
	var m := ShaderMaterial.new(); m.shader = sh
	m.set_shader_parameter(&"ink", tex); m.set_shader_parameter(&"lit", lit); m.set_shader_parameter(&"dyed", dyed)
	m.set_shader_parameter(&"seed", seed); m.set_shader_parameter(&"len", long); m.set_shader_parameter(&"wide", w1)
	node.material_override = m
	root.add_child(node); bodies.append(node)

func fonts_() -> Array:
	var gg := FontFile.new(); gg.data = FileAccess.get_file_as_bytes(OUT + "gg.woff2")
	var tk := FontVariation.new(); tk.base_font = load("res://art/fonts/teko/Teko-Variable.ttf"); tk.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
	return [gg, tk, load("res://art/fonts/rajdhani/Rajdhani-Bold.ttf")]

func scarf() -> void:
	bare()
	var F := fonts_()
	var ink := Color(0.07, 0.035, 0.04); var bone := Color(0.93, 0.80, 0.62)
	for f in 1:
		clear()
		var t := tamer("cacciatore", Vector3(-1.12, 0, 0.1), Vector2(0.5, 1))
		t.model().feet_light().visible = false
		var names := ["Riprendi", "Mappa", "Squadra", "Cimeli", "Opzioni", "Esci"]
		var neck := Vector3(-1.03, 1.70, 0.0)
		for k in 6:
			var on := k == 1
			var deg: float = [19.5, 8.0, -5.5, -13.8, -21.8, -29.8][k]
			var tex := word([[names[k], 960 if on else 1330, 300 if on else 290, ink if on else bone, f, 8 if f == 1 else -34]], F)
			strip(neck + Vector3(0, -0.012 * k, 0.12 if on else -0.05 - 0.02 * absf(k - 2.5)), deg_to_rad(deg), 2.76 if on else 2.5 + 0.12 * sin(k * 2.0), 0.10, 0.39 if on else 0.215, k * 1.9 + 0.6, tex, 1.12 if on else 0.42, 2.0, 0.4 if on else 0.3)
		await shot(Vector3(0.0, 1.55, 0), 3.0, -4, 0, 36, "scarf_%d" % f)
	quit()

func options() -> void:
	bare()
	var F := fonts_()
	var ink := Color(0.07, 0.035, 0.04); var bone := Color(0.93, 0.80, 0.62)
	var t := tamer("cacciatore", Vector3(1.22, 0, 0.35), Vector2(-0.75, 1))
	t.model().feet_light().visible = false
	var rows := [["Musica", "7", 0.70], ["Effetti", "8", 0.80], ["Tremolio", "4", 0.40], ["Schermo intero", "sì", 1.0], ["Velocità dello sguardo", "5", 0.50], ["Lo sguardo gira", "sempre", 1.0]]
	for k in 6:
		var on := k == 0
		var share: float = rows[k][2]
		var y := 2.33 - 0.285 * k
		var tex := word([[rows[k][0], 170, 225 if on else 205, ink if on else bone, 0, -26], [rows[k][1], 2060 if share < 1.0 or k == 3 else 1700, 225 if on else 205, bone, 0, -26]], F)
		strip(Vector3(-1.62 + 0.05 * sin(k * 3.0), y, 0.05 if on else -0.1), deg_to_rad(-1.5), 2.35 if on else 2.2, 0.24 if on else 0.2, 0.27 if on else 0.215, k * 2.3 + 1.0, tex, 1.12 if on else 0.62, share, 0.42)
	await shot(Vector3(0.0, 1.55, 0), 3.0, -4, 0, 36, "options")
	quit()
