shader_type spatial;
render_mode unshaded, cull_back;
// L'acqua ferma attorno al tombino: riflette tutto il pozzo. Una goccia ogni tanto fa i cerchi.
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform float pool = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float r = length(wp.xz);
	if (r < 0.64) discard;
	if (pool > 0.5) {
		vec2 q = wp.xz * 3.1;
		float w = sin(q.x + 1.3 * sin(q.y * 0.7 + TIME * 0.5)) + sin(q.y * 1.3 - TIME * 0.4 + 1.7 * sin(q.x * 0.6));
		vec3 back = texture(mirror, vec2(SCREEN_UV.x + w * 0.004, 1.0 - SCREEN_UV.y - w * 0.004)).rgb;
		float line = smoothstep(0.16, 0.0, abs(w));
		ALBEDO = mix(vec3(0.02, 0.22, 0.17), back, 0.55) + vec3(0.06, 0.34, 0.24) * line * 0.5;
		ALPHA = 0.80;
	} else {
	vec2 drop = wp.xz - vec2(1.0, 0.9);
	float d = length(drop);
	float wave = sin(d * 26.0 - TIME * 7.0) * exp(-d * 2.2) * 0.012 * exp(-fract(TIME * 0.22) * 2.4);
	vec3 seen = texture(mirror, vec2(SCREEN_UV.x + wave, 1.0 - SCREEN_UV.y - wave)).rgb;
	float steep = clamp(dot(normalize(VIEW), normalize((VIEW_MATRIX * vec4(0, 1, 0, 0)).xyz)), 0.0, 1.0);
	ALBEDO = seen * mix(0.92, 0.45, smoothstep(0.1, 0.8, steep)) + vec3(0.004, 0.007, 0.004);
	ALPHA = mix(0.92, 0.62, smoothstep(0.2, 0.9, steep));
}
}
