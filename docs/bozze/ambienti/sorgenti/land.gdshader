shader_type spatial;
render_mode cull_back, specular_disabled, diffuse_lambert;
// Bozza: terreno a tre toni sopra e tre sui fianchi, a quadretti; in basso può brillare (la lava).
uniform vec3 top1 : source_color; uniform vec3 top2 : source_color; uniform vec3 top3 : source_color;
uniform vec3 side1 : source_color; uniform vec3 side2 : source_color; uniform vec3 side3 : source_color;
uniform float edge = 0.62;
uniform vec3 hot : source_color = vec3(0.0);
uniform float hot_under = -99.0;
uniform float sea = -99.0; // sotto quest'acqua lo specchio non vede il fondo
uniform float grain = 14.0;
varying vec3 wp; varying vec3 wn;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 97.0); }
float v(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return v(p) * 0.5 + v(p * 2.1 + 7.0) * 0.28 + v(p * 4.3 + 3.0) * 0.22; }
vec3 pick(vec3 a, vec3 b, vec3 c, float t) { return t < 0.40 ? a : (t < 0.60 ? b : c); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	if (wp.y < sea && CAMERA_POSITION_WORLD.y < sea) discard;
	vec3 n = normalize(wn); vec3 a = abs(n);
	vec2 p = a.y > max(a.x, a.z) ? wp.xz : (a.x > a.z ? wp.zy : wp.xy);
	vec2 q = floor(p * grain) / grain; float dz = (h(floor(p * grain)) - 0.5) * 0.09;
	float f = fbm(q * 0.55) + dz; float strata = v(vec2(q.x * 0.25, q.y * 1.7));
	vec3 c = pick(side1, side2, side3, f * 0.6 + strata * 0.4);
	if (n.y + dz + (f - 0.5) * 0.3 > edge) c = pick(top1, top2, top3, f * 0.7 + fbm(q * 0.13 + 4.0) * 0.32);
	float lava = step(wp.y + (f - 0.5) * 0.5, hot_under);
	float crust = step(0.53, fbm(q * 1.3 + 20.0));
	ALBEDO = mix(c, hot * 0.2, lava); EMISSION = hot * lava * mix(1.6, 0.35, crust); ROUGHNESS = 1.0;
}
