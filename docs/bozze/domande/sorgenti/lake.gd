extends SceneTree
# BOZZA (da buttare): il lago delle domande. Opzioni dopo --: --stills=<cartella> --at=1,2,3 ; --half (metà misura)
const FONT: Font = preload("res://art/fonts/grenze_gotisch/GrenzeGotisch-Bold.woff2")
const TAMER: PackedScene = preload("res://scenes/duel_tamer.tscn")
const FILTER: PackedScene = preload("res://scenes/hd2d_filter.tscn")
const SCARF: Shader = preload("res://shaders/scarf.gdshader")
const CONFIG: QuestionsConfig = preload("res://data/config/questions.tres")
const EYES: EyeMap = preload("res://data/config/eyes.tres")
const MOON := Vector3(-0.09, 0.105, -1.0)
const BONE := Color(0.93, 0.88, 0.79)
const COMMON := 1
const WATER := 2
const MIRROR := 4
const REAL := 8
const NOISE := """
float grain(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float blotch(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(grain(i),grain(i+vec2(1,0)),f.x),mix(grain(i+vec2(0,1)),grain(i+vec2(1,1)),f.x),f.y);}
float blotches(vec2 p){return blotch(p)*0.55+blotch(p*2.1+7.3)*0.3+blotch(p*4.3+1.7)*0.15;}
"""
const SKY := """shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 moon; uniform float clock; uniform float red=0.0; uniform float dim=1.0;
varying vec3 world;
NOISE
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec3 eye=normalize(world); eye.y=abs(eye.y); float high=eye.y;
 vec3 c=mix(vec3(0.20,0.255,0.31),vec3(0.055,0.082,0.125),smoothstep(0.0,0.26,high));
 c=mix(c,vec3(0.012,0.018,0.034),smoothstep(0.18,0.7,high));
 float a=atan(eye.x,-eye.z); if(a>1.95){a-=6.2831853;}
 vec2 g=vec2(a*70.0,eye.y*90.0);
 float star=step(0.975,grain(floor(g)))*smoothstep(0.16,0.0,length(fract(g)-0.5));
 c+=vec3(0.8,0.88,1.0)*star*(0.35+0.65*sin(clock*1.6+grain(floor(g))*30.0))*smoothstep(0.1,0.35,high)*0.8;
 vec3 m=normalize(moon); float d=acos(clamp(dot(eye,m),-1.0,1.0));
 float R=0.135; float disc=smoothstep(R+0.0015,R-0.0015,d);
 c+=vec3(0.42,0.46,0.46)*exp(-max(d-R,0.0)*9.0)*0.62*(1.0-disc)+vec3(0.35,0.33,0.27)*exp(-max(d-R,0.0)*45.0)*0.5*(1.0-disc);
 vec2 face=vec2(a-atan(m.x,-m.z),eye.y-m.y)/R;
 float sea=smoothstep(0.42,0.68,blotches(face*1.7+3.1));
 vec3 mc=mix(vec3(0.96,0.91,0.79),vec3(0.70,0.68,0.62),sea*0.85);
 mc*=mix(0.80,1.0,smoothstep(-1.0,0.6,face.y))*mix(1.0,0.86,smoothstep(0.6,1.0,length(face)));
 c=mix(c,mc,disc);
 float cl=blotch(vec2(a*4.0+clock*0.018,high*34.0))*0.6+blotch(vec2(a*11.0+clock*0.03,high*80.0))*0.4;
 cl=smoothstep(0.50,0.80,cl)*smoothstep(0.0,0.05,high)*smoothstep(0.42,0.12,high);
 c=mix(c,vec3(0.10,0.125,0.16)+vec3(0.5,0.47,0.40)*exp(-d*7.0),cl*0.72);
 float l=dot(c,vec3(0.3,0.5,0.2)); c=mix(c,mix(vec3(1.05,0.10,0.10),vec3(0.92,0.13,0.09),disc)*l,red);
 ALBEDO=c*dim+(grain(FRAGCOORD.xy+fract(clock)*61.0)-0.5)*0.0045;
}"""
const LAKE := """shader_type spatial; render_mode unshaded, shadows_disabled;
uniform sampler2D mirror: source_color, filter_linear, repeat_disable; uniform float clock; uniform float calm=1.0; uniform vec4 rings[4]; uniform vec3 deep=vec3(0.006,0.011,0.018);
varying vec3 world;
NOISE
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec2 p=world.xz; float far=length(world-CAMERA_POSITION_WORLD);
 vec2 n=vec2(blotches(p*vec2(1.1,3.2)+clock*vec2(0.10,0.22))-0.5, blotches(p*vec2(1.6,5.0)-clock*vec2(0.07,0.31)+9.0)-0.5);
 vec2 push=n*vec2(0.012,0.05)*calm*(0.35+0.65*smoothstep(1.0,14.0,far));
 float glint=0.0;
 for(int k=0;k<4;k++){ vec2 q=p-rings[k].xy; float r=length(q); float age=rings[k].z; float w=rings[k].w;
  float x=(r-age*0.75); float wave=sin(x*17.0)*exp(-x*x*5.0)*exp(-age*0.55)*w; push+=normalize(q+vec2(1e-4))*wave*vec2(0.018,0.03); glint+=max(wave,0.0)*0.07; }
 vec2 uv=vec2(SCREEN_UV.x,1.0-SCREEN_UV.y)+push*vec2(1.0,-1.0);
 vec3 c=texture(mirror,uv).rgb;
 vec3 v=normalize(CAMERA_POSITION_WORLD-world); float fres=mix(0.50,0.93,pow(1.0-clamp(v.y,0.0,1.0),3.0));
 c=mix(deep,c,fres)+vec3(0.5,0.56,0.6)*glint;
 ALBEDO=c+(grain(FRAGCOORD.xy+fract(clock)*37.0)-0.5)*0.0045;
}"""
const FLAT := """shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 low; uniform vec3 top; uniform float tall=1.0; uniform vec3 rim=vec3(0.0); uniform vec3 moon=vec3(0,0.2,-1); uniform float rim_on=0.0; uniform float dim=1.0;
varying float h;
void vertex(){h=VERTEX.y/tall;}
void fragment(){vec3 m=normalize((VIEW_MATRIX*vec4(moon,0.0)).xyz); float e=pow(1.0-abs(dot(normalize(NORMAL),vec3(0,0,1))),2.0); ALBEDO=(mix(low,top,clamp(h,0.0,1.0))+rim*rim_on*e*clamp(dot(normalize(NORMAL),m)*1.5+0.5,0.0,1.0))*dim;}"""
const FOG := """shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
uniform float clock; uniform float seed; uniform float thick=0.4; uniform vec3 tone=vec3(0.24,0.29,0.34); uniform float red=0.0;
NOISE
void fragment(){vec2 q=vec2(UV.x*7.0+clock*0.05+seed*5.0,UV.y*1.6+seed); float a=smoothstep(0.30,0.8,blotches(q))*smoothstep(1.0,0.72,UV.y)*smoothstep(0.0,0.75,UV.y)*smoothstep(0.0,0.2,UV.x)*smoothstep(1.0,0.8,UV.x);ALBEDO=mix(tone,vec3(0.22,0.035,0.035),red);ALPHA=a*thick;}"""
const BEAST := """shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled, blend_mix;
uniform sampler2D art: source_color, filter_linear_mipmap; uniform float lit=0.0; uniform float shown=1.0; uniform vec2 rim=vec2(-0.012,-0.02); uniform vec4 eyes[8]; uniform int count=0; uniform vec3 eye_tone=vec3(0.95,0.88,0.7); uniform float awake=1.0; uniform vec3 rim_tone=vec3(0.62,0.68,0.70);
void fragment(){vec4 o=texture(art,UV); float b=texture(art,UV+rim).a; float e=smoothstep(0.6,0.2,b); float lum=dot(o.rgb,vec3(0.3,0.5,0.2));
 vec3 night=mix(vec3(0.012,0.016,0.026),vec3(0.05,0.065,0.09),lum); vec3 c=mix(night,o.rgb*vec3(0.80,0.84,0.95),lit); c+=rim_tone*e*mix(0.8,0.55,lit);
 float g=0.0; for(int k=0;k<count;k++){float d=length((UV-eyes[k].xy)*vec2(1.0,1.5))/max(eyes[k].z,0.012); g=max(g,smoothstep(1.0,0.75,d));}
 c=mix(c,eye_tone,g*awake*(1.0-lit)); ALBEDO=c; ALPHA=o.a*shown; }"""
const GLOW := """shader_type spatial; render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
uniform float open=0.0; uniform float power=1.0; uniform vec3 tone=vec3(1.0,0.03,0.02);
void fragment(){vec2 q=(UV-0.5)*2.0; float a=0.0; for(int k=0;k<2;k++){vec2 c=q-vec2(k==0?-0.34:0.34,0.0); c.y+=(k==0?-1.0:1.0)*c.x*0.28; c.y/=max(open,0.03); float d=length(c*vec2(1.0,2.1)); a+=smoothstep(0.17,0.10,d)*1.3+exp(-d*7.0)*0.35;}
 ALBEDO=tone*a*power+vec3(0.4,0.12,0.06)*smoothstep(1.0,1.5,a)*power; ALPHA=min(a,1.0)*step(0.01,open);}"""
const OTHER := """shader_type spatial; render_mode unshaded, cull_back;
uniform sampler2D cloth: source_color, filter_nearest_mipmap; uniform sampler2D plain: source_color, filter_nearest_mipmap; uniform float shown=1.0; uniform float clock;
NOISE
varying vec3 world; void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){vec4 o=texture(cloth,UV); float near=smoothstep(0.02,0.05,distance(o.rgb,texture(plain,UV).rgb));
 float l=dot(o.rgb,vec3(0.3,0.5,0.2)); float e=pow(1.0-abs(dot(normalize(NORMAL),normalize(VIEW))),1.6);
 float v=1.0-smoothstep(0.02,0.07,abs(blotch(world.xy*7.0+clock*0.15)-0.5));
 vec3 c=mix(vec3(0.030,0.010,0.058),vec3(0.17,0.075,0.28),l*1.8)+vec3(0.50,0.30,0.78)*(e*0.42+v*0.13);
 c=mix(c,o.rgb*1.3+0.05,near); float g=1.0-step(0.75,o.a); c=mix(c,vec3(1.7,0.10,0.05),g); ALBEDO=mix(vec3(0.02,0.028,0.04),c,shown); if(grain(floor(FRAGCOORD.xy*0.5))>shown*1.4){discard;}}"""
# scatto: da, a (secondi), occhio da/a, guarda da/a, fov da/a
var shots: Array = [
 [0.0, 13.0, Vector3(1.22,0.40,13.5), Vector3(0.86,0.55,9.6), Vector3(-3.7,2.1,-3), Vector3(-3.1,1.95,-3), 36.0, 33.0],
 [13.0, 25.5, Vector3(-3.3,0.75,6.6), Vector3(-2.2,0.95,6.0), Vector3(1.75,2.75,-3), Vector3(1.75,2.65,-3), 46.0, 44.0],
 [25.5, 33.0, Vector3(1.25,1.18,-1.75), Vector3(0.82,1.52,-1.42), Vector3(-0.10,1.42,0.2), Vector3(-0.05,1.56,0.2), 34.0, 30.0],
 [33.0, 45.0, Vector3(-0.95,1.62,2.1), Vector3(-0.78,1.66,1.75), Vector3(0.75,1.40,-6), Vector3(0.75,1.38,-6), 40.0, 38.0],
 [45.0, 58.0, Vector3(0.35,0.95,-6.4), Vector3(0.05,0.62,-4.3), Vector3(-0.1,0.55,0), Vector3(-0.48,-1.05,0), 38.0, 29.5],
 [58.0, 70.0, Vector3(0.30,0.62,6.2), Vector3(0.22,0.72,5.2), Vector3(2.0,1.25,-5), Vector3(2.0,1.20,-5), 38.0, 36.0],
]
var clock := 0.0
var cam: Camera3D
var mir: Camera3D
var board: SubViewport
var sky: ShaderMaterial
var lake: ShaderMaterial
var clocks: Array[ShaderMaterial] = []
var tamer: TamerModel
var other: TamerModel
var other_skin: ShaderMaterial
var strips: Array[ScarfStrip] = []
var glows: Array = []
var beasts: Array = []
var ink: Control
var world: Node3D
var stills := ""
var at: PackedFloat32Array = []
var hooks: PackedVector3Array = []
var wet := false
var tree_mat: ShaderMaterial
var wait := 0
var shooting := false
var length := 70.0
var alone := false
var from := 0.0

func sh(code: String) -> ShaderMaterial:
	var s := Shader.new(); s.code = code.replace("NOISE", NOISE)
	var m := ShaderMaterial.new(); m.shader = s
	if code.contains("clock"): clocks.append(m)
	return m

func add(mesh: Mesh, m: Material, pos: Vector3, layer := COMMON) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = mesh; i.material_override = m; i.position = pos; i.layers = layer
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.extra_cull_margin = 200.0
	world.add_child(i); return i

func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--stills="): stills = a.trim_prefix("--stills=")
		if a == "--no": alone = true
		if a.begins_with("--from="): from = float(a.trim_prefix("--from="))
		if a.begins_with("--to="): length = float(a.trim_prefix("--to="))
		if a.begins_with("--at="): at = PackedFloat32Array(Array(a.trim_prefix("--at=").split(",")).map(func(x: String) -> float: return float(x)))

var built := false
func _build() -> void:
	built = true
	root.size = Vector2i(1920, 1080); root.scaling_3d_scale = 0.6; root.msaa_3d = Viewport.MSAA_4X
	world = Node3D.new(); root.add_child(world)
	cam = Camera3D.new(); cam.far = 600.0; cam.cull_mask = COMMON | WATER | REAL; world.add_child(cam); cam.current = true
	board = SubViewport.new(); board.size = Vector2i(1280, 720); board.world_3d = root.find_world_3d(); board.msaa_3d = Viewport.MSAA_2X
	board.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(board)
	mir = Camera3D.new(); mir.far = 600.0; mir.cull_mask = COMMON | MIRROR; board.add_child(mir); mir.current = true
	sky = sh(SKY); sky.set_shader_parameter(&"moon", MOON)
	var ball := SphereMesh.new(); ball.radius = 400.0; ball.height = 800.0; ball.radial_segments = 48; ball.rings = 24
	add(ball, sky, Vector3.ZERO)
	lake = sh(LAKE); lake.set_shader_parameter(&"mirror", board.get_texture())
	var pl := PlaneMesh.new(); pl.size = Vector2(700, 700); add(pl, lake, Vector3.ZERO, WATER)
	_ridges(); _fog(); _tree(); _people(); _eyes(); _beasts()
	var f: Hd2dFilter = FILTER.instantiate()
	f.config = f.config.duplicate(); f.config.tint = Color(0.97, 1.0, 1.04); f.config.blur_pixels = 1.6; f.config.sharp_half_height = 0.34; f.config.vignette = 0.62; f.config.bloom_strength = 0.55; f.config.bloom_threshold = 0.55; f.config.saturation = 1.0
	root.add_child(f)
	var top := CanvasLayer.new(); top.layer = 5; root.add_child(top)
	ink = Control.new(); ink.size = Vector2(1920, 1080);  ink.draw.connect(_ink); top.add_child(ink)
	if stills != "":
		RenderingServer.render_loop_enabled = false; length = at[-1] + 1.0

func _ridges() -> void:
	for r: Array in [[190.0, 13.0, 3.0, Color(0.115,0.155,0.20)], [130.0, 7.5, 7.0, Color(0.062,0.09,0.125)], [88.0, 3.6, 12.0, Color(0.024,0.037,0.056)]]:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := FastNoiseLite.new(); n.seed = int(r[2]); n.frequency = 0.9
		var pts: PackedVector3Array = []
		for k: int in 361:
			var a := TAU * k / 360.0
			var dip := 1.0 - 0.72 * exp(-pow(wrapf(a - PI * 1.5, -PI, PI) / 0.30, 2.0))
			var h: float = r[1] * (0.35 + 0.65 * absf(n.get_noise_2d(cos(a) * r[2], sin(a) * r[2]) * 1.8)) * dip
			if r[0] < 100.0: h += absf(sin(k * 2.7)) * 1.3 * dip
			pts.append(Vector3(cos(a) * r[0], h, sin(a) * r[0]))
		for k: int in 360:
			var a := pts[k]; var b := pts[k + 1]
			for v: Vector3 in [a, b, Vector3(a.x, -1, a.z), b, Vector3(b.x, -1, b.z), Vector3(a.x, -1, a.z)]: st.add_vertex(v)
		st.generate_normals()
		var m := sh(FLAT); m.set_shader_parameter(&"low", Vector3(0.16,0.205,0.245) if r[0] > 100 else Vector3(0.045,0.063,0.085)); var c: Color = r[3]; m.set_shader_parameter(&"top", Vector3(c.r, c.g, c.b)); m.set_shader_parameter(&"tall", r[1] * 0.7)
		add(st.commit(), m, Vector3.ZERO)

func _fog() -> void:
	for k: int in 7:
		var m := sh(FOG); m.set_shader_parameter(&"seed", k * 1.37); m.set_shader_parameter(&"thick", [0.62, 0.5, 0.45, 0.36, 0.3, 0.22, 0.16][k])
		var q := QuadMesh.new(); var d: float = [84.0, 60.0, 42.0, 28.0, 18.0, 11.0, 7.0][k]; q.size = Vector2(d * 3.4, d * 0.10 + 1.0)
		add(q, m, Vector3(0, q.size.y * 0.5 - 0.02, -d))

func _limb(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	var w := (b - a).normalized(); var u := w.cross(Vector3(0.3, 0.1, 1)).normalized(); var v := w.cross(u)
	for k: int in 6:
		var p := TAU * k / 6.0; var q := TAU * (k + 1) / 6.0
		var np := u * cos(p) + v * sin(p); var nq := u * cos(q) + v * sin(q)
		for e: Array in [[a + np * ra, np], [b + np * rb, np], [a + nq * ra, nq], [a + nq * ra, nq], [b + np * rb, np], [b + nq * rb, nq]]:
			st.set_normal(e[1]); st.add_vertex(e[0])

var rng := RandomNumberGenerator.new()
func _grow(st: SurfaceTool, from: Vector3, way: Vector3, long: float, r: float, deep: int) -> void:
	var p := from; var w := way
	var parts := 5
	for k: int in parts:
		w = (w + Vector3(rng.randf_range(-0.22, 0.22), rng.randf_range(-0.12, 0.16), rng.randf_range(-0.16, 0.16))).normalized()
		var n := p + w * long / parts
		_limb(st, p, n, lerpf(r, r * 0.55, float(k) / parts), lerpf(r, r * 0.55, float(k + 1) / parts))
		p = n
		if deep > 0 and k >= 1 and rng.randf() < 0.75:
			var side := w.rotated(Vector3(0, 0, 1), rng.randf_range(0.5, 1.1) * (1 if rng.randf() < 0.5 else -1)).rotated(Vector3.UP, rng.randf_range(-0.6, 0.6))
			_grow(st, p, side, long * rng.randf_range(0.42, 0.62), r * 0.45 * (1.0 - k * 0.1), deep - 1)
	if deep > 0: _grow(st, p, w, long * 0.55, r * 0.5, deep - 1)

func _tree() -> void:
	rng.seed = 11
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o := Vector3(4.9, -0.1, -3.2)
	# tronco storto, verso la luna
	var trunk := [o, o + Vector3(-0.12, 1.1, 0), o + Vector3(0.06, 2.3, 0.1), o + Vector3(-0.35, 3.6, 0), o + Vector3(-0.75, 4.7, 0)]
	var rad := [0.42, 0.30, 0.25, 0.21, 0.17]
	for k: int in 4: _limb(st, trunk[k], trunk[k + 1], rad[k], rad[k + 1])
	for k: int in 6: # radici
		var a := TAU * k / 6.0 + 0.3; _limb(st, o + Vector3(cos(a) * 0.2, 0.5, sin(a) * 0.2), o + Vector3(cos(a) * 1.0, -0.05, sin(a) * 0.8), 0.17, 0.04)
	# il ramo lungo delle sciarpe
	var br: PackedVector3Array = [trunk[3], Vector3(3.7, 4.05, -3.1), Vector3(2.7, 4.42, -3.0), Vector3(1.6, 4.52, -2.95), Vector3(0.5, 4.42, -2.95), Vector3(-0.6, 4.18, -3.0), Vector3(-1.5, 4.12, -3.0), Vector3(-2.1, 3.92, -3.0)]
	for k: int in br.size() - 1:
		_limb(st, br[k], br[k + 1], 0.17 - k * 0.021, 0.17 - (k + 1) * 0.021)
		if k > 0:
			_grow(st, br[k], Vector3(-0.5, 0.9, rng.randf_range(-0.3, 0.3)).normalized(), 1.25 - k * 0.1, 0.055, 1)
	for w: Array in [[trunk[4], Vector3(-0.5, 1, 0), 2.2, 0.15], [trunk[4], Vector3(0.7, 0.8, 0.1), 2.3, 0.13], [trunk[3], Vector3(1, 0.7, -0.1), 2.1, 0.12], [trunk[2], Vector3(1, 0.45, 0.1), 1.5, 0.08]]:
		_grow(st, w[0], (w[1] as Vector3).normalized(), w[2], w[3], 3)
	tree_mat = sh(FLAT); tree_mat.set_shader_parameter(&"low", Vector3(0.010,0.014,0.021)); tree_mat.set_shader_parameter(&"top", Vector3(0.012,0.017,0.026)); tree_mat.set_shader_parameter(&"tall", 6.0)
	tree_mat.set_shader_parameter(&"rim", Vector3(0.33,0.38,0.42)); tree_mat.set_shader_parameter(&"rim_on", 0.65); tree_mat.set_shader_parameter(&"moon", MOON + Vector3(0, 0.25, 0))
	add(st.commit(), tree_mat, Vector3.ZERO)
	for k: int in 8:
		var x := lerpf(-1.75, 3.35, k / 7.0); var y := 4.3
		for j: int in br.size() - 1:
			if x <= br[j].x and x >= br[j + 1].x: y = lerpf(br[j + 1].y, br[j].y, (x - br[j + 1].x) / (br[j].x - br[j + 1].x))
		hooks.append(Vector3(x, y + 0.02, -2.93))
		var s := ScarfStrip.new(); world.add_child(s); s.setup(SCARF, FONT, 0.5, 0.0, k); s.dye(CONFIG.scarves[k].shades)
		s.root = hooks[k]; s.root_width = 0.16; s.width = 0.30; s.length = 1.75; s.roll = 0.0; s.extra_cull_margin = 100.0; strips.append(s)
	if alone: strips[2].dye(CONFIG.alone_scarf.shades)

func _people() -> void:
	tamer = TAMER.instantiate(); world.add_child(tamer)
	other = TAMER.instantiate(); world.add_child(other)
	for t: TamerModel in [tamer, other]:
		t.config = t.config.duplicate(); t.config.resting = TamerModel.IDLE; t.config.gesture = TamerModel.GLANCE; t.config.glance_after = Vector2(200, 300)
	_wear(false)
	var look := TamerLook.new(); look.own_scarf = CONFIG.scarves[2].cloth
	look.put_all(load("res://data/tamer/sets/hood.tres"))
	var dull: TamerLook = look.copy(); dull.own_scarf = CONFIG.alone_scarf.cloth; other.wear_look(dull, null); var plain: Texture2D = other.painted(&"cloth")
	other.wear_look(look, null); other.shade(&"shadow_color", Color.TRANSPARENT); other.set_feet_light(Color.TRANSPARENT, 0, 0)
	other_skin = sh(OTHER); other_skin.set_shader_parameter(&"cloth", other.painted(&"cloth")); other_skin.set_shader_parameter(&"plain", plain)
	other.body().material_override = other_skin; other.body().layers = MIRROR
	other.position = Vector3(-0.98, 0, 0.05); other.scale = Vector3.ONE * 1.06
	other.face_now(Vector2(0.12, -1.0)); other.stand()

func _wear(on: bool) -> void:
	wet = on
	var look := TamerLook.new(); look.own_scarf = CONFIG.scarves[2].cloth if on and not alone else CONFIG.alone_scarf.cloth
	tamer.wear_look(look, null)
	tamer.shade(&"shadow_color", Color.TRANSPARENT); tamer.set_feet_light(Color.TRANSPARENT, 0, 0); tamer.set_outline(Color.TRANSPARENT, 0.0)
	tamer.paint(&"moon_direction", MOON + Vector3(0, 0.3, 0)); tamer.paint(&"rim_color", Color(0.66, 0.74, 0.80)); tamer.paint(&"rim_strength", 2.6)
	tamer.paint(&"rim_from", 0.2); tamer.paint(&"tone_dark", Color(0.24, 0.29, 0.38)); tamer.paint(&"tone_middle", Color(0.42, 0.48, 0.58)); tamer.paint(&"tone_light", Color(0.72, 0.78, 0.86))
	tamer.stand()

func _eyes() -> void:
	rng.seed = 5
	for k: int in 34:
		var m := sh(GLOW); var q := QuadMesh.new(); var d := rng.randf_range(16.0, 46.0); var x := rng.randf_range(-0.62, 0.72) * d
		q.size = Vector2.ONE * rng.randf_range(0.9, 1.7) * (0.6 + d * 0.022)
		glows.append([add(q, m, Vector3(x, rng.randf_range(0.55, 1.5), -d)), m, rng.randf_range(0.0, 5.2)])

func _beasts() -> void:
	var who: Array[MonsterData] = [preload("res://data/monsters/medusa_ciclope.tres"), preload("res://data/monsters/lemure.tres"), preload("res://data/monsters/tartaruga_cyborg.tres")]
	for k: int in 3:
		var m := sh(BEAST); var tex := who[k].sprite_at(0); m.set_shader_parameter(&"art", tex)
		var list := EYES.eyes_for(tex); var out: Array[Vector4] = []
		for e: Vector3 in list: out.append(Vector4(e.x, e.y, e.z, 0))
		m.set_shader_parameter(&"count", mini(out.size(), 8)); while out.size() < 8: out.append(Vector4(9, 9, 0.01, 0))
		m.set_shader_parameter(&"eyes", out.slice(0, 8))
		var q := QuadMesh.new(); q.size = Vector2.ONE * 1.25
		beasts.append([add(q, m, Vector3([0.95, 2.3, 3.65][k], 0.60, -4.0)), m, k])

func _process(delta: float) -> bool:
	if not built:
		_build(); clock = from
		if from > 26.0: _wear(true)
		_pose(0.0); return false
	delta = minf(delta, 1.0 / 30.0)
	if shooting:
		wait += 1
		if wait < 3: return false
		root.get_texture().get_image().save_png("%s/%05.1f.png" % [stills, at[0]]); print("foto ", at[0]); at.remove_at(0)
		RenderingServer.render_loop_enabled = false; shooting = false
		if at.is_empty(): return true
	clock += delta
	_pose(delta)
	if stills != "" and clock >= at[0]:
		RenderingServer.render_loop_enabled = true; shooting = true; wait = 0
	return clock >= length

func ease_in_out(x: float) -> float: return x * x * (3.0 - 2.0 * x)

func _pose(delta: float) -> void:
	var s: Array = shots[0]
	for one: Array in shots:
		if clock >= one[0]: s = one
	var k := clampf((clock - s[0]) / (s[1] - s[0]), 0.0, 1.0); k = lerpf(k, ease_in_out(k), 0.5)
	var eye: Vector3 = (s[2] as Vector3).lerp(s[3], k) + Vector3(sin(clock * 0.5) * 0.012, sin(clock * 0.37) * 0.010, 0)
	cam.fov = lerpf(s[6], s[7], k); cam.look_at_from_position(eye, (s[4] as Vector3).lerp(s[5], k))
	if s[0] == 45.0: cam.basis = cam.basis.rotated(cam.basis.z.normalized(), PI * ease_in_out(clampf((clock - 47.4) / 4.6, 0.0, 1.0)))
	var b := cam.basis; var flip := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	mir.fov = cam.fov; mir.transform = Transform3D(Basis(flip.call(b.x), -flip.call(b.y), flip.call(b.z)), flip.call(eye))
	for m: ShaderMaterial in clocks: m.set_shader_parameter(&"clock", clock)
	# il vento cresce con le sciarpe
	if clock > 26.0 and not wet: _wear(true)
	tamer.visible = true
	tamer.face_now(Vector2(-0.05, -1.0) if clock < 45.0 or clock > 58.0 else Vector2(-0.1, 1.0).rotated(0.0) if false else Vector2(-0.05, -1.0))
	# sciarpe
	for j: int in 8:
		var out := smoothstep(0.0, 1.6, clock - 14.6 - j * 0.22)
		var chosen := j == 2
		var gone := smoothstep(0.0, 1.4, clock - 23.0 - j * 0.05)
		var lit := lerpf(0.62, 0.74, 0.5 + 0.5 * sin(clock + j)) if not chosen else lerpf(0.72, 1.12, smoothstep(19.0, 20.0, clock))
		if not chosen: lit *= 1.0 - 0.45 * smoothstep(19.0, 20.5, clock)
		strips[j].roll = out * (1.0 if chosen else 1.0 - gone)
		strips[j].lit = lit; strips[j].fold = 0.75
		var gust := 0.16 + 0.10 * sin(clock * 0.9 + j * 0.5)
		strips[j].angle = -PI * 0.5 - gust * 1.6
		if chosen and clock > 23.0:
			var fly := smoothstep(0.0, 2.4, clock - 23.2)
			strips[j].root = hooks[j].lerp(Vector3(-0.1, 1.75, 0.1), fly * fly) + Vector3(0, sin(fly * PI) * 0.5, 0)
			strips[j].angle = lerpf(strips[j].angle, 0.25, fly); strips[j].fold = 1.0 + fly
		strips[j].visible = clock < 25.5
		if alone:
			strips[j].visible = j == 2 and clock < 25.5 and clock > 19.0
			strips[j].roll = smoothstep(0.0, 2.5, clock - 19.2) if j == 2 and clock < 25.5 else 0.0; strips[j].lit = 1.25; strips[j].fold = 0.35
			if j == 2 and clock < 23.0: strips[j].angle = -PI * 0.5 - 0.02 * sin(clock * 0.6)
		strips[j].advance(delta, 0.0, clock * (0.5 if alone else 1.8))
		if clock >= 25.5: strips[j].visible = false
	for g: Array in glows:
		var o := smoothstep(0.0, 0.5, clock - 37.2 - g[2]) * (1.0 - smoothstep(44.5, 45.0, clock))
		if fmod(clock + g[2] * 3.0, 4.3) < 0.12: o *= 0.1
		(g[1] as ShaderMaterial).set_shader_parameter(&"open", o); (g[1] as ShaderMaterial).set_shader_parameter(&"power", 1.15 * o)
		(g[0] as Node3D).visible = o > 0.01
		(g[0] as Node3D).look_at(Vector3(eye.x, (g[0] as Node3D).position.y, eye.z), Vector3.UP, true)
	var blood := smoothstep(37.5, 42.5, clock) * 0.88 * (1.0 - smoothstep(44.9, 45.0, clock))
	for m: ShaderMaterial in clocks: m.set_shader_parameter(&"red", blood)
	var seen := smoothstep(49.5, 53.5, clock); other.visible = clock > 45.0 and clock < 58.0; other_skin.set_shader_parameter(&"shown", seen)
	for e: Array in beasts:
		var i: int = e[2]; var come := smoothstep(0.0, 5.0, clock - 59.5 - i * 1.1)
		var n: Node3D = e[0]; n.visible = clock > 58.0; n.position = Vector3([1.15, 2.4, 3.65][i], 0.60 + absf(sin(clock * 3.0 + i)) * 0.06 * (1.0 - come), lerpf(-9.5, -2.6 - 0.3 * absf(i - 1.0), come))
		(e[1] as ShaderMaterial).set_shader_parameter(&"shown", smoothstep(0.0, 1.5, clock - 58.6 - i * 1.1)); (e[1] as ShaderMaterial).set_shader_parameter(&"lit", smoothstep(66.0, 67.0, clock) if i == 1 else 0.0)
	# cerchi nell'acqua
	var rings: Array[Vector4] = [Vector4(0, 0, fmod(clock, 5.0), 0.8), Vector4(0.1, 0, fmod(clock + 2.4, 5.0), 0.6), Vector4(-1.0, -0.1, fmod(clock, 3.4), smoothstep(49.0, 50.0, clock) * float(clock < 58.0) * 0.9), Vector4(beasts[1][0].position.x, beasts[1][0].position.z, fmod(clock, 2.0), float(clock > 59.5) * 0.8)]
	lake.set_shader_parameter(&"rings", rings); lake.set_shader_parameter(&"calm", 0.35 if clock >= 45.0 and clock < 58.0 else 1.0)
	if alone:
		var out := 1.0 - 0.62 * smoothstep(12.0, 16.5, clock)
		sky.set_shader_parameter(&"dim", out); lake.set_shader_parameter(&"calm", lerpf(1.0, 0.0, smoothstep(11.5, 14.0, clock)))
	ink.queue_redraw()

func say(text: String, t0: float, t1: float, pos: Vector2, size := 72) -> void:
	if clock < t0 or clock > t1 + 0.7: return
	var words := text.split(" "); var wide := FONT.get_string_size(text, 0, -1, size).x; var x := pos.x - wide * 0.5
	for k: int in words.size():
		var a := smoothstep(0.0, 0.8, clock - t0 - k * 0.17) * (1.0 - smoothstep(0.0, 0.7, clock - t1))
		ink.draw_string(FONT, Vector2(x + 2, pos.y + 3), words[k], 0, -1, size, Color(0, 0, 0, a * 0.55))
		ink.draw_string(FONT, Vector2(x, pos.y), words[k], 0, -1, size, Color(BONE, a)); x += FONT.get_string_size(words[k] + " ", 0, -1, size).x

func answers(list: PackedStringArray, pick: int, t0: float, t1: float, pos: Vector2, gap: float) -> void:
	for k: int in list.size():
		var a := smoothstep(0.0, 0.6, clock - t0 - k * 0.2) * (1.0 - smoothstep(0.0, 0.4, clock - t1 - (0.8 if k == pick else 0.0)))
		var hot := smoothstep(0.0, 0.3, clock - t0 - 1.5) if k == pick else 0.0
		var w := FONT.get_string_size(list[k], 0, -1, 50).x; var p := Vector2(pos.x + (k - (list.size() - 1) * 0.5) * gap - w * 0.5, pos.y)
		ink.draw_string(FONT, p + Vector2(2, 3), list[k], 0, -1, 50, Color(0, 0, 0, a * 0.6)); ink.draw_string(FONT, p, list[k], 0, -1, 50, Color(BONE, a * lerpf(0.42, 1.0, hot)))

func _ink() -> void:
	var dark := 1.0 - smoothstep(1.5, 5.0, clock)
	for cut: float in [13.0, 25.5, 33.0, 45.0, 58.0]: dark = maxf(dark, 1.0 - smoothstep(0.0, 0.45, absf(clock - cut)))
	dark = maxf(dark, smoothstep(68.6, 69.6, clock))
	ink.draw_rect(Rect2(0, 0, 1920, 1080), Color(0, 0, 0, dark))
	ink.draw_rect(Rect2(0, 0, 1920, 128), Color.BLACK); ink.draw_rect(Rect2(0, 952, 1920, 128), Color.BLACK)
	say("Ami qualcuno in questo mondo?", 6.0, 12.0, Vector2(610, 520), 74)
	answers(["Sì.", "No."], 1 if alone else 0, 8.2, 11.2, Vector2(610, 625), 240)
	if alone: say("Mi dispiace.", 16.0, 22.0, Vector2(500, 810), 70)
	else:
		say("Con quale colore descriveresti", 16.2, 22.6, Vector2(500, 775), 60); say("questo qualcuno?", 17.0, 22.6, Vector2(500, 845), 60)
	say("Cosa ti fa più paura?", 34.0, 43.6, Vector2(600, 800), 72)
	answers(["Restare senza nessuno.", "Arrivare tardi.", "Quello che ho dentro.", "Che mi si dimentichi."], 0, 36.0, 42.6, Vector2(960, 1030), 455)
	say("Se chi ami diventasse un mostro,", 46.6, 57.0, Vector2(960, 1008), 60)
	say("sapresti ancora chi è?", 51.6, 57.0, Vector2(960, 1064), 60)
	say("Chi viene con te?", 60.6, 67.4, Vector2(1090, 290), 72)
	if clock > 66.0: say("Voltino", 66.2, 68.4, cam.unproject_position((beasts[1][0] as Node3D).position + Vector3(0, 0.62, 0)) + Vector2(0, -26), 58)
