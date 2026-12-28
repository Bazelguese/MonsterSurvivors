shader_type spatial;
render_mode unshaded, cull_back;
// L'acqua della conca: riflette davvero (una seconda telecamera capovolta) e si increspa sotto la cascata.
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform vec3 deep : source_color = vec3(0.03, 0.16, 0.16);
uniform vec3 shallow : source_color = vec3(0.12, 0.42, 0.36);
uniform float shine = 1.0;
varying vec3 wp;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 97.0); }
float v(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = floor(wp.xz * 14.0) / 14.0;
	float near = length(q - vec2(0.0, -13.0));
	float churn = exp(-near * 0.22);
	float slow = TIME * 0.35;
	vec2 push = vec2(v(q * vec2(1.5, 5.0) + vec2(0.0, slow)) - 0.5, v(q * vec2(1.2, 6.0) + vec2(9.0, 9.0 - slow)) - 0.5) * (0.014 + 0.05 * churn);
	vec3 seen = texture(mirror, vec2(SCREEN_UV.x + push.x, 1.0 - SCREEN_UV.y - push.y)).rgb;
	float steep = clamp(dot(normalize(VIEW), normalize((VIEW_MATRIX * vec4(0, 1, 0, 0)).xyz)), 0.0, 1.0);
	float depth = clamp((7.6 - abs(length(q) - 0.0)) / 3.5, 0.0, 1.0) ;
	depth *= smoothstep(2.4, 4.2, length(q));
	vec3 own = mix(shallow, deep, smoothstep(0.0, 1.0, depth + (v(q * 1.3) - 0.5) * 0.3)) * shine;
	vec3 c = mix(own, seen, mix(0.85, 0.28, smoothstep(0.05, 0.6, steep)));
	// Anelli e schiuma sotto la cascata.
	float ring = sin(near * 5.5 - TIME * 2.2 + v(q * 1.6) * 5.0);
	if (ring > 0.80 - churn * 0.5 && near < 9.0) c = mix(c, vec3(0.75, 0.88, 0.84) * shine, 0.18 + churn * 0.6);
	float edge = v(q * 3.0) * 0.4;
	ALBEDO = c;
}
