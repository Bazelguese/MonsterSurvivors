#include "res://shaders/terrain.gdshaderinc"
uniform vec2 free_at = vec2(0.0);
uniform float free_reach = 0.0;
uniform float clock = 0.0;
uniform float flash = 0.0;
uniform float cloud_dark = 0.45;
uniform vec3 fog_color : source_color = vec3(0.1);
uniform vec2 fog_span = vec2(26.0, 60.0);
uniform vec3 flash_color : source_color = vec3(0.75, 0.85, 1.0);
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vnoise(p) * 0.55 + vnoise(p * 2.1 + 7.3) * 0.3 + vnoise(p * 4.7 + 1.7) * 0.15; }
// Quanto il posto e' libero (0-1), e la cresta dell'onda che avanza.
vec2 freed(vec2 p) {
	float d = distance(p, free_at) + (vnoise(p * 0.7) - 0.5) * 3.0;
	return vec2(smoothstep(0.8, -0.8, d - free_reach), smoothstep(1.6, 0.0, abs(d - free_reach)) * step(0.01, free_reach));
}
float sky_light(vec2 p, float open) {
	float c = fbm(p * 0.045 + vec2(clock * 0.16, clock * 0.05));
	return mix(1.0 - cloud_dark * smoothstep(0.42, 0.56, c), 1.12, open * 0.7);
}
vec3 aired(vec3 c, float far) { return mix(c, fog_color, smoothstep(fog_span.x, fog_span.y, far) * 0.9); }
