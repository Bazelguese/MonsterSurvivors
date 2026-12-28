// Un habitat (tools/habitat_model.py): il colore, l'ombra delle pieghe e la luce propria (alfa) sono sulle punte;
// qui diventano pittura a quadretti, coi toni netti come il resto dell'hub.
shader_type spatial;
render_mode cull_back, specular_disabled;
uniform float grain = 24.0;
uniform float speckle = 0.34;
uniform float glow_power = 1.6;
// Quanto si muove col vento (foglie, erba), e da che quota.
uniform float sway = 0.0;
uniform float clock = 0.0;
varying vec3 wp;
varying vec3 wn;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 97.0); }
float v(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sway * sin(clock * 1.3 + wp.x * 0.7 + wp.z) * 0.5;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 a = abs(wn);
	vec2 p = (a.y > max(a.x, a.z) ? wp.xz : (a.x > a.z ? wp.zy : wp.xy)) + 40.0;
	vec2 q = floor(p * grain) / grain;
	float f = v(q * 1.1) * 0.5 + v(q * 2.7 + 7.0) * 0.3 + v(q * 6.0 + 3.0) * 0.2 + (h(floor(p * grain)) - 0.5) * 0.12;
	float tone = f < 0.36 ? -1.0 : (f < 0.60 ? 0.0 : 1.0);
	ALBEDO = COLOR.rgb * (1.0 + speckle * tone);
	ROUGHNESS = 1.0;
	EMISSION = COLOR.rgb * COLOR.a * glow_power;
}
void light() {
	// Tre toni, non una sfumatura.
	float lit = clamp(dot(NORMAL, LIGHT) * 0.75 + 0.25, 0.0, 1.0);
	lit = lit < 0.22 ? lit * 0.6 : (lit < 0.62 ? mix(0.34, 0.5, lit) : mix(0.8, 1.0, lit));
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR;
}
