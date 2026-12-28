// L'acqua di un habitat: riflette davvero (HubMirror), si increspa sotto la cascata e attorno a chi ci entra.
shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform vec3 deep : source_color = vec3(0.02, 0.075, 0.10);
uniform vec3 shallow : source_color = vec3(0.05, 0.30, 0.32);
// Dove cade la cascata (x, z), e chi è nell'acqua (x, z, quanto).
uniform vec2 fall = vec2(1.8, -7.0);
uniform vec3 swimmer = vec3(0.0);
uniform float clock = 0.0;
varying vec3 wp;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 97.0); }
float v(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = floor(wp.xz * 18.0) / 18.0 + 60.0;
	vec2 at = q - 60.0;
	float near = length(at - fall);
	float churn = exp(-near * 0.38);
	float slow = clock * 0.35;
	vec2 push = vec2(v(q * vec2(1.5, 5.0) + vec2(0.0, slow)) - 0.5, v(q * vec2(1.2, 6.0) + vec2(9.0, 9.0 - slow)) - 0.5) * (0.016 + 0.06 * churn);
	vec3 seen = texture(mirror, vec2(SCREEN_UV.x + push.x, 1.0 - SCREEN_UV.y - push.y)).rgb;
	float steep = clamp(dot(normalize(VIEW), normalize((VIEW_MATRIX * vec4(0, 1, 0, 0)).xyz)), 0.0, 1.0);
	vec3 own = mix(deep, shallow, smoothstep(0.35, 0.75, v(q * 0.55 + slow * 0.2) * 0.7 + churn * 0.6));
	// Il fondo che balla: la luce rotta dalle onde.
	float web = abs(v(q * 2.6 + vec2(slow, 0.0)) - v(q * 2.6 + vec2(4.0, slow * 1.3))) ;
	own += vec3(0.05, 0.22, 0.20) * smoothstep(0.07, 0.0, web) * smoothstep(9.0, 2.0, length(at - vec2(0.5, -2.5)));
	vec3 c = mix(own, seen, mix(0.88, 0.30, smoothstep(0.05, 0.6, steep)));
	float ring = sin(near * 5.0 - clock * 2.4 + v(q * 1.6) * 5.0);
	if (ring > 0.86 - churn * 0.7 && near < 6.5) c = mix(c, vec3(0.55, 0.78, 0.80), 0.10 + churn * 0.75);
	float off = length(at - swimmer.xy);
	if (swimmer.z > 0.0 && off < 2.6 && sin(off * 9.0 - clock * 4.0 + v(q * 2.0) * 1.5) > 0.78) c = mix(c, vec3(0.55, 0.80, 0.85), swimmer.z * 0.5 * (1.0 - off / 2.6));
	ALBEDO = c;
}
