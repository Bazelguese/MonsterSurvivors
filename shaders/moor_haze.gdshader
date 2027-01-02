// La foschia bassa da cui esce il domatore della notte scorsa: un piano posato sul rilievo, a chiazze che
// girano piano attorno a lui.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/terrain.gdshaderinc"
#include "res://shaders/duel_noise.gdshaderinc"

uniform vec2 centre = vec2(0.0);
uniform float radius = 9.0;
uniform float there = 0.0;
uniform float clock = 0.0;
uniform vec3 day_tint = vec3(1.0);
uniform vec3 tone : source_color = vec3(0.50, 0.44, 0.66);

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float up = ground_at(wp.xz) + 0.16;
	VERTEX.y += up - wp.y;
	wp.y = up;
}

void fragment() {
	vec2 p = (floor(wp.xz * 7.0) + 0.5) / 7.0 - centre;
	float far = length(p) / radius;
	float spin = clock * 0.12 / (0.4 + far);
	p = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * p;
	float thick = blotches(p * 0.42 + vec2(clock * 0.05, 0.0)) * 1.5 - 0.35;
	ALBEDO = tone * mix(vec3(1.0), day_tint, 0.6);
	// A gradini, come il resto della brughiera.
	ALPHA = floor(clamp(thick, 0.0, 1.0) * smoothstep(1.0, 0.25, far) * there * 7.0) / 7.0 * 0.62;
}
