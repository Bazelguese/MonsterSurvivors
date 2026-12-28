// Le fiamme attorno al mostro che evolve: un foglio rivolto alla telecamera, i piedi in basso. Toni netti,
// come le fiamme disegnate addosso ai mostri.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform float clock = 0.0;
// Quanto sono alte (0-1 del foglio) e quanto è larga la base.
uniform float power = 0.0;
uniform float wide = 0.5;
// Quanto sono fitte: davanti se ne vedono meno, e il corpo resta visibile.
uniform float dense = 1.0;
uniform float seed = 0.0;
uniform vec3 ramp[4] : source_color;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float y = 1.0 - UV.y;
	if (power <= 0.01) {
		discard;
	}
	float h = y / power;
	// Lingue: strette, che salgono in fretta e ondeggiano di più in alto.
	float sway = (noise(vec2(x * 2.0 + seed, y * 3.0 - clock * 1.9)) - 0.5) * 0.5 * h;
	vec2 p = vec2((x + sway) * 8.5 + seed * 7.0, y * 3.8 - clock * 3.1);
	float n = noise(p) * 0.62 + noise(p * vec2(2.1, 1.7) + 5.0) * 0.38;
	float body = 1.0 - pow(abs(x + sway) / max(wide * (1.0 - 0.45 * h), 0.02), 2.4);
	float k = min(body, 1.0) * dense + (n - 0.5) * 1.7 - h * 1.2 + 0.1;
	// Dove nasce non è mai una riga: tocca terra a ciuffi, e ai lati si solleva.
	float root = 0.012 + 0.05 * noise(vec2(x * 13.0 + seed, clock * 2.3)) + 0.05 * x * x;
	k -= 1.6 * smoothstep(root + 0.035, root - 0.01, y);
	if (k < 0.0) {
		discard;
	}
	ALBEDO = k > 0.72 ? ramp[3] : k > 0.42 ? ramp[2] : k > 0.16 ? ramp[1] : ramp[0];
	ALPHA = smoothstep(0.0, 0.05, k);
}
