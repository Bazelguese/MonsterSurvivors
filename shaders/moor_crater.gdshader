// Il cratere della stella nella brughiera: terra bruciata, un orlo di terra smossa e crepe che si raffreddano.
// Resta per tutta la partita. Un piano posato sul rilievo, a pixel come il terreno.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/terrain.gdshaderinc"

uniform vec2 middle = vec2(0.0);
uniform float radius = 8.0;
uniform float age = 0.0;  // secondi da quando è caduta
uniform float clock = 0.0;
uniform vec3 day_tint = vec3(1.0);
uniform vec3 burnt : source_color = vec3(0.075, 0.062, 0.060);
uniform vec3 ash : source_color = vec3(0.17, 0.145, 0.13);
uniform vec3 turned : source_color = vec3(0.30, 0.225, 0.16);
uniform vec3 ember : source_color = vec3(0.95, 0.34, 0.10);

varying vec3 wp;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float up = ground_at(wp.xz) + 0.07;
	VERTEX.y += up - wp.y;
	wp.y = up;
}

void fragment() {
	vec2 p = (floor(wp.xz * 9.0) + 0.5) / 9.0;
	vec2 q = p - middle;
	float around = atan(q.y, q.x);
	float far = length(q) / radius + (vnoise(vec2(around * 4.0, 3.0)) - 0.5) * 0.16 + (vnoise(p * 1.6) - 0.5) * 0.12;
	float grain = h21(p * 3.7);
	// L'orlo si perde nell'erba a granelli.
	if (far > 0.96 || (far > 0.78 && grain < (far - 0.78) / 0.18)) {
		discard;
	}
	vec3 color = far > 0.70 ? turned : far > 0.34 ? ash : burnt;
	color *= 0.88 + 0.24 * step(0.55, vnoise(p * 2.3 + 5.0));
	// Le crepe partono dal masso, sempre più sottili.
	float spokes = abs(fract(around / 6.2832 * 11.0 + (vnoise(p * 0.9) - 0.5) * 0.9) - 0.5) * 2.0;
	float crack = step(spokes * far * 2.2, 0.10) * step(far, 0.72);
	float hot = exp(-age / 14.0) * 1.1 + 0.12 * (1.0 + sin(clock * 1.3));
	color = color * day_tint;
	ALBEDO = mix(color, ember * (0.9 + 0.3 * sin(clock * 2.0 + far * 9.0)), crack * step(far * 0.9, hot));
}
