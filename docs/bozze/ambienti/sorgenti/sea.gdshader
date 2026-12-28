shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;
// Bozza: acqua ferma che riflette, con un suo colore e poche increspature.
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform vec3 own : source_color; uniform vec3 line : source_color; uniform float clear = 0.7; uniform float rough = 0.006; uniform float lines = 0.5;
uniform vec3 far_tone : source_color; uniform float far_from = 60.0;
varying vec3 wp;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 97.0); }
float v(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = floor(wp.xz * 12.0) / 12.0;
	float w = v(q * vec2(0.7, 3.0)) - 0.5;
	vec3 seen = texture(mirror, vec2(SCREEN_UV.x + w * rough, 1.0 - SCREEN_UV.y - w * rough * 2.0)).rgb;
	float steep = clamp(dot(normalize(VIEW), normalize((VIEW_MATRIX * vec4(0, 1, 0, 0)).xyz)), 0.0, 1.0);
	vec3 c = mix(own, seen, clear * mix(1.0, 0.45, smoothstep(0.1, 0.7, steep)));
	float r = v(q * vec2(0.5, 2.6) + 30.0) * 0.6 + v(q * vec2(1.5, 7.0)) * 0.4;
	if (abs(r - 0.5) < 0.012 * lines && -VERTEX.z < 34.0 + 20.0 * r) c = mix(c, line, 0.6);
	ALBEDO = mix(c, far_tone, smoothstep(far_from * 0.4, far_from, -VERTEX.z));
}
