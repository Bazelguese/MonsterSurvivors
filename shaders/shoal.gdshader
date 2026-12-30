// Il banco del martin pescatore (WileView): un cerchio d'acqua posato sul rilievo, a puntini, con le
// onde che corrono verso il centro. Più onde, più nemici.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/terrain.gdshaderinc"
uniform float lift = 0.09;
uniform float clock = 0.0;  // secondi di gioco
uniform vec2 center = vec2(0.0);
uniform float size = 2.0;
uniform float waves = 1.0;
uniform float seen = 1.0;  // 0-1: compare e sparisce
uniform vec3 deep : source_color = vec3(0.07, 0.29, 0.42);
uniform vec3 light : source_color = vec3(0.62, 0.92, 1.0);
varying vec3 wp;

const float DOTS = 9.0;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float up = ground_at(wp.xz) + lift;
	VERTEX.y += up - wp.y;
	wp.y = up;
}

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

void fragment() {
	vec2 grid = floor(wp.xz * DOTS);
	vec2 at = (grid + 0.5) / DOTS - center;
	float far = length(at) / size;
	if (far > 1.0) { discard; }
	float around = atan(at.y, at.x);
	float ripple = far + 0.02 * sin(around * 5.0 + clock * 1.6);
	float wave = fract(ripple * waves + clock * 0.55);
	float crest = smoothstep(0.74, 0.84, wave) * smoothstep(1.0, 0.92, wave);
	float rim = smoothstep(1.0 - 0.16 / size, 1.0 - 0.1 / size, far);
	float body = step(h21(grid), 0.42) * 0.34;
	ALBEDO = mix(deep, light, max(crest * 0.85, rim));
	ALPHA = max(body, max(crest * 0.62, rim * 0.8)) * step(h21(grid + 7.0), seen);
}
