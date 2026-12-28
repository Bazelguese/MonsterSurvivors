# Gli shader delle bozze: quelli del gioco con dentro un "look" in più.
R = "/home/user/MonsterSurvivors/shaders/"
def rd(n): return open(R + n).read()
def sub(t, *pairs):
    for a, b in pairs:
        assert t.count(a) == 1, (t.count(a), a[:90]); t = t.replace(a, b)
    return t
inc = sub(rd("wilds.gdshaderinc"),
 ("uniform float in_woods = 0.0;", """uniform float in_woods = 0.0;
uniform int look = 0;
uniform vec3 mist_color : source_color = vec3(0.3);
uniform float mist_most = 0.0;
uniform vec3 glow_color : source_color = vec3(0.3, 0.9, 0.8);"""),
 ("	return mix(c, wood_air, near);", """	c = mix(c, wood_air, near);
	if (mist_most > 0.0) {
		float up = world.y - ground_at(world.xz);
		float bank = smoothstep(0.36, 0.66, fbm(world.xz * 0.032 + vec2(clock * 0.012, 3.0)));
		c = mix(c, mist_color, mist_most * bank * smoothstep(3.6, 0.2, up) * smoothstep(9.0, 38.0, d));
	}
	return c;"""),
 ("// Pieno sole o ombra", """// Dove crescono a gruppi: larghi (x) e stretti (y).
vec2 patches(vec2 p) { return vec2(vnoise(p * 0.055 + 33.0), vnoise(p * 0.12 + 71.0)); }
// Pieno sole o ombra"""))
INC = '#include "res://shaders/wilds.gdshaderinc"'
def out(n, t): open(n, "w").write(t.replace(INC, inc))
g = sub(rd("wilds_ground.gdshader"),
 ("		float leaves = wood * step(0.90, grain) * step(0.42, m);\n		c = mix(c, mix(vec3(0.36, 0.21, 0.09), vec3(0.62, 0.38, 0.13), step(0.955, grain)), leaves);",
  """		float leaves = look > 0 ? 0.0 : wood * step(0.90, grain) * step(0.42, m);
		c = mix(c, mix(vec3(0.36, 0.21, 0.09), vec3(0.62, 0.38, 0.13), step(0.955, grain)), leaves);
		if (look > 0 && wood > 0.0) {
			// Sotto le chiome il terriccio, fuori il muschio; poi le foglie, una per una, a mucchi.
			float shelter = light.b * 0.9 + (fbm(p * 0.20 + 5.0) - 0.5) * 1.3 + litter_more;
			float bed = smoothstep(0.36, 0.40, shelter);
			c = mix(c, mix(litter_a, litter_b, smoothstep(0.48, 0.52, m)), wood * bed * 0.92);
			float soft = smoothstep(0.55, 0.58, vnoise(p * 0.14 + 80.0) + (m - 0.5) * 0.45 + (grain - 0.5) * 0.10);
			c = mix(c, mix(moss_a, moss_b, smoothstep(0.40, 0.62, vnoise(p * 2.6) * 0.7 + grain * 0.3)), wood * soft * moss_much);
			vec2 fine = floor(wp.xz * 22.0) / 22.0;
			for (int k = 0; k < 2; k++) {
				vec2 s = fine * (1.5 + 0.7 * float(k)) + float(k) * 7.3;
				vec2 cell = floor(s); float luck = h21(cell + 1.7);
				vec2 r = s - cell - 0.32 - 0.36 * vec2(h21(cell + 3.1), h21(cell + 6.4));
				float a = luck * 40.0; r = vec2(r.x * cos(a) - r.y * sin(a), r.x * sin(a) + r.y * cos(a));
				float on = step(abs(r.x) / 0.27 + abs(r.y) / 0.13, 1.0) * step(1.0 - leaf_much * smoothstep(0.22, 0.6, shelter), h21(cell + 9.2)) * step(away, 75.0);
				vec3 one = mix(leaf_x, leaf_y, step(0.5, fract(luck * 7.0)));
				c = mix(c, one * (0.8 + 0.4 * step(0.0, r.y)), on * wood);
			}
		}"""),
 ("varying vec3 wp;\n", """uniform vec3 litter_a : source_color; uniform vec3 litter_b : source_color;
uniform vec3 moss_a : source_color; uniform vec3 moss_b : source_color;
uniform vec3 leaf_x : source_color; uniform vec3 leaf_y : source_color;
uniform vec3 trail_a : source_color; uniform vec3 trail_b : source_color;
uniform float litter_more = 0.0; uniform float moss_much = 0.8; uniform float leaf_much = 0.4;
varying vec3 wp;
"""),
 ("	if (quarter_kind == 2) { worn", """	if (look > 0) {
		// Il sentiero: terra battuta scura, più chiara in mezzo, sassi, erba che la mangia ai lati.
		road = g.r * 16.0 + (m - 0.5) * 4.6 + (vnoise(p * 0.35 + 9.0) - 0.5) * 2.6;
		bare = smoothstep(4.0, 3.7, road) * (1.0 - 0.9 * step(0.70, vnoise(p * 1.1 + 4.0)) * step(2.9, road));
		worn = mix(trail_a, trail_b, smoothstep(0.44, 0.50, vnoise(p * vec2(0.8, 0.8) + 2.0) + (2.0 - road) * 0.10));
		worn *= 0.92 + 0.16 * step(0.55, streak);
		vec2 q = floor(wp.xz * 18.0) / 18.0 * 1.25; vec2 nest_ = floor(q);
		vec2 st = q - nest_ - 0.3 - 0.4 * vec2(h21(nest_ + 1.0), h21(nest_ + 2.0));
		float big = 0.10 + 0.17 * h21(nest_ + 3.0);
		float stone_ = step(length(st * vec2(1.0, 1.35)), big) * step(0.52, h21(nest_ + 4.0));
		worn = mix(worn, mix(trail_b * 0.75, trail_b * 1.5, step(st.y + st.x * 0.4, big * 0.1)), stone_);
	}
	if (quarter_kind == 2) { worn"""),
 ("	ALBEDO = aired(c, wp", """	if (look == 2 && wood > 0.0) { c += glow_color * 0.20 * smoothstep(0.62, 0.86, patches(wp.xz).y) * wood * (0.8 + 0.2 * sin(clock * 0.8 + wp.x * 0.2)) * smoothstep(3.0, 5.0, road); }
	ALBEDO = aired(c, wp"""))
out("ground.gdshader", g)
pl = sub(rd("wilds_plant.gdshader"),
 ("varying flat float sun;", "varying flat float sun;\nvarying flat float shines;\nuniform vec3 cap_color : source_color = vec3(0.6);\nuniform vec3 bloom_color : source_color = vec3(0.6);"),
 ("	} else {\n		kind = who < 0.4", """		if (look > 0) {
			vec2 a = patches(feet);
			// Alto sotto le chiome e a macchie; dove si combatte erba bassa e spazio.
			float tall = max(smoothstep(0.56, 0.62, vnoise(feet * 0.05 + 12.0)), smoothstep(0.42, 0.52, light.b)) * smoothstep(5.5, 7.5, g.r * 16.0);
			bool high = tall > 0.3 + 0.4 * who;
			thick = high ? 0.72 : 0.30 + 0.45 * smoothstep(0.40, 0.65, a.y);
			kind = high ? (who < 0.55 ? 15.0 : (who < 0.8 ? 4.0 : 14.0)) : (who < 0.45 ? 5.0 : (who < 0.75 ? 1.0 : 8.0));
			if (look == 2 && !high && a.x > 0.5) { kind = 6.0; }
			if (look == 3) { kind = high ? (who < 0.6 ? 15.0 : 4.0) : (who < 0.4 ? 12.0 : (who < 0.7 ? 7.0 : 5.0)); }
			size *= high ? 1.0 : 0.82;
			if (a.x < 0.40 && fract(tint * 5.3) > 0.86) { kind = 10.0; bud = bloom_color; }
			if (a.y > 0.66 && fract(tint * 3.1) > (look == 2 ? 0.62 : 0.84)) { kind = 9.0; bud = cap_color; size *= high ? 0.5 : 0.7; thick += 0.5; }
		}
	} else {
		kind = who < 0.4"""),
 ("	if (kind > 3.5 && kind < 4.5) { size *= 1.15; }", "	if (kind > 3.5 && kind < 4.5) { size *= 1.15; }\n	if (kind > 14.5) { size *= 1.6; }\n	if (look > 0) {\n		// Attorno al domatore, e fra lui e chi guarda, le piante stanno basse.\n		vec2 eye = CAMERA_POSITION_WORLD.xz; vec2 to = walker - eye; float full = max(length(to), 0.1); to /= full;\n		float along = dot(feet - eye, to); float aside = abs(dot(feet - eye, vec2(-to.y, to.x)));\n		size *= mix(0.42, 1.0, max(smoothstep(3.0, 9.0, away) * smoothstep(1.5, 5.0, aside + max(along - full, 0.0)), 0.0));\n	}\n	shines = look == 2 && ((kind > 8.5 && kind < 9.5) || kind == 6.0) ? 1.0 : 0.0;"),
 ("/ vec2(4.0, 2.0);", "/ vec2(4.0, 4.0);"),
 ("fract(suv.y * 2.0)", "fract(suv.y * 4.0)"),
 ("	c = burn.x > 0.0 ? c * 1.1 : lit_by(c, sun);", "	c = burn.x > 0.0 ? c * 1.1 : (shines * step(0.5, s.g) * step(0.3, s.r) > 0.0 ? c * 1.15 : lit_by(c, sun));"))
out("plant.gdshader", pl)
tr = sub(rd("wilds_tree.gdshader"),
 ("uniform vec3 bark_dark", "uniform float barky = 0.0;\nuniform vec3 moss_a : source_color; uniform vec3 moss_b : source_color;\nuniform vec3 bark_dark"),
 ("	float dab = vnoise(face * 1.5", "	if (look > 0) { face = vec2(face.x * 0.8 + face.y * 0.6, face.y * 0.8 - face.x * 0.6) * vec2(1.0, 1.9); }\n	float dab = vnoise(face * 1.5"),
 ("+ (own.x - 0.5) * 0.20 - 0.04;", "+ (own.x - 0.5) * 0.20 - 0.04;\n		if (look > 0) { tone = kind.g * 0.42 + dab * 0.34 + n.y * 0.20 + slant * 0.10 + (own.x - 0.5) * 0.16 + 0.03; }"),
 ("		c = lit_by(c, smoothstep(0.05, 0.16, slant) * mix(0.3", """		if (look > 0) {
			float side = dot(normalize(vec3(n.x, 0.0, n.z) + 0.001), normalize(vec3(0.6, 0.0, -0.8))) * 0.5 + 0.5;
			float grows = side * 0.75 + (vnoise(vec2((q.x + q.z) * 1.3, q.y * 0.7) + own.x * 20.0) - 0.5) * 1.2 + smoothstep(5.5, 0.2, above) * 0.42 + n.y * 0.4 - 0.62;
			c = mix(c, mix(moss_a, moss_b, smoothstep(0.35, 0.65, dab)), smoothstep(0.0, 0.05, grows) * barky * (1.0 - ill));
		}
		c = lit_by(c, smoothstep(0.05, 0.16, slant) * mix(0.3"""))
out("tree.gdshader", tr)
pr = tr.replace("	if (kind.r > 0.5) {", """	if (kind.r > 0.6 && kind.r < 0.9) {
		c = lit_by(mix(vec3(0.22, 0.15, 0.10), vec3(0.62, 0.47, 0.32), step(0.45, fract(length(q.zy) * 5.0)) * 0.4 + kind.g * 0.5), 0.75);
	} else if (kind.r > 0.4 && kind.r < 0.6) {
		c = mix(stone_a, stone_b, smoothstep(0.1, 0.2, slant + (dab - 0.5) * 0.3));
		c = mix(c, stone_c, smoothstep(0.62, 0.68, slant + (dab - 0.5) * 0.3));
		c = mix(c, mix(moss_a, moss_b, smoothstep(0.4, 0.6, dab)), smoothstep(0.42, 0.5, n.y + (dab - 0.5) * 0.7) * barky);
		c = lit_by(c, smoothstep(0.05, 0.16, slant));
	} else if (kind.r > 0.15 && kind.r < 0.4) {
		c = cap_color * (0.62 + 0.45 * kind.g);
		if (look != 2) { c = lit_by(c, 0.8); }
	} else if (kind.r > 0.5) {""", 1)
pr = sub(pr, ("uniform float barky = 0.0;", "uniform float barky = 0.0;\nuniform vec3 stone_a : source_color; uniform vec3 stone_b : source_color; uniform vec3 stone_c : source_color; uniform vec3 cap_color : source_color;"))
out("prop.gdshader", pr)
out("spark.gdshader", """shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, blend_add, depth_draw_never;
// Lucciole (o foglie che cadono): un puntino con l'alone, che gira piano.
uniform vec3 cam_right = vec3(1, 0, 0); uniform vec3 cam_up = vec3(0, 1, 0);
uniform vec3 tone : source_color = vec3(1.0); uniform float clock = 0.0; uniform float big = 0.16;
varying flat float lit;
void vertex() {
	float s = INSTANCE_CUSTOM.x * 40.0;
	vec3 at = MODEL_MATRIX[3].xyz + vec3(sin(clock * 0.5 + s), sin(clock * 0.8 + s * 2.0) * 0.5, cos(clock * 0.4 + s * 1.7)) * 0.8;
	lit = 0.55 + 0.45 * sin(clock * 1.9 + s * 3.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at + (cam_right * (UV.x - 0.5) + cam_up * (0.5 - UV.y)) * big * (0.7 + INSTANCE_CUSTOM.y), 1.0)).xyz;
}
void fragment() {
	vec2 q = floor((UV - 0.5) * 14.0 + 0.5) / 7.0; float d = length(q);
	ALBEDO = tone * lit * (step(d, 0.22) * 1.6 + 0.26 * step(d, 0.55) + 0.14 * step(d, 0.95));
}""")
out("beam.gdshader", """shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, blend_add, depth_draw_never;
// Un raggio di luna: una striscia stesa lungo la luce, che si spegne in alto, in basso e ai lati.
uniform vec3 tone : source_color = vec3(1.0); uniform vec3 way = vec3(0.0, 1.0, 0.0); uniform float clock = 0.0;
varying flat float own; varying vec3 at_;
void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz; own = INSTANCE_CUSTOM.x;
	vec3 side = normalize(cross(way, foot - CAMERA_POSITION_WORLD));
	at_ = foot + way * (1.0 - UV.y) * 15.0 + side * (UV.x - 0.5) * (1.6 + 3.2 * own);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at_, 1.0)).xyz;
}
void fragment() {
	float t = 1.0 - UV.y; float side = abs(UV.x - 0.5) * 2.0;
	float edge = smoothstep(1.0, 0.75, side) * (0.6 + 0.4 * step(0.45, fract(UV.x * 3.0 + own * 5.0)));
	float near = smoothstep(4.0, 12.0, distance(at_, CAMERA_POSITION_WORLD));
	ALBEDO = tone * edge * smoothstep(0.0, 0.05, t) * pow(1.0 - t, 1.3) * near * (0.75 + 0.25 * sin(clock * 0.4 + own * 30.0));
}""")
