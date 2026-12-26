// Una fila di colline (o di cime d'alberi, con teeth) attorno alla radura:
// una striscia dipinta su un cilindro largo.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform float hills = 6.0;
uniform float base = 0.4;
uniform float swell = 0.4;
uniform float row_seed = 0.0;
// Quanto è seghettata la cima.
uniform float teeth = 0.0;
// Quanto è rosso il cielo dietro.
uniform float rage = 0.0;
uniform float dark = 0.0;

float grain(float x) {
	return fract(sin(x * 127.1 + row_seed * 31.7) * 43758.5);
}

float wave(float x) {
	float f = fract(x);
	return mix(grain(floor(x)), grain(floor(x) + 1.0), f * f * (3.0 - 2.0 * f));
}

void fragment() {
	float x = UV.x * hills * 6.0;
	float top = base + swell * (wave(x) * 0.6 + wave(x * 2.3) * 0.27 + wave(x * 6.1) * 0.1);
	top += teeth * grain(floor(x * 9.0)) * (1.0 - abs(fract(x * 9.0) * 2.0 - 1.0));
	float up = 1.0 - UV.y;
	if (up > top) {
		discard;
	}
	ALBEDO = mix(low, high, pow(clamp(up / top, 0.0, 1.0), 1.6)) + high * 0.35 * smoothstep(0.02, 0.0, top - up);
	ALBEDO = mix(ALBEDO, dot(ALBEDO, vec3(0.35, 0.4, 0.25)) * vec3(1.6, 0.3, 0.6), rage) * (1.0 - dark * 0.6);
}
