shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/moor.gdshaderinc"
uniform sampler2D sheet : filter_linear_mipmap;
uniform vec3 cam_right = vec3(1, 0, 0);
uniform vec3 cam_up = vec3(0, 1, 0);
uniform vec2 walker = vec2(0.0);
uniform float wind = 0.16;
uniform vec3 leaf_low : source_color;
uniform vec3 leaf_high : source_color;
uniform vec3 flower : source_color;
uniform vec3 free_low : source_color;
uniform vec3 free_high : source_color;
uniform vec3 free_flower : source_color;
uniform vec3 ink : source_color = vec3(0.05, 0.04, 0.07);
varying vec2 suv; varying vec2 feet; varying float tint; varying float kind;
void vertex() {
	feet = MODEL_MATRIX[3].xz; float size = INSTANCE_CUSTOM.y; kind = INSTANCE_CUSTOM.x;
	if (kind > 5.5 && kind < 6.5) { size *= 1.0 - freed(feet).x; } tint = INSTANCE_CUSTOM.w;
	vec2 q = vec2(UV.x - 0.5, 1.0 - UV.y);
	float wave = sin(clock * 2.1 - feet.x * 0.35 - feet.y * 0.2) * 0.7 + sin(clock * 4.3 + feet.x * 0.9) * 0.3;
	vec2 away = feet - walker; float push = smoothstep(1.7, 0.2, length(away));
	vec3 bend = cam_right * wave * wind + vec3(away.x, 0.0, away.y) / max(length(away), 0.1) * push * 0.7;
	float stiff = INSTANCE_CUSTOM.x > 5.5 ? 0.15 : 1.0;
	VERTEX = vec3(feet.x, ground_at(feet) - 0.03, feet.y) + (cam_right * q.x + cam_up * q.y * (1.0 - push * 0.35 * stiff)) * size + bend * q.y * q.y * size * stiff;
	float u = INSTANCE_CUSTOM.z > 0.5 ? 1.0 - UV.x : UV.x;
	suv = (vec2(mod(INSTANCE_CUSTOM.x, 4.0), floor(INSTANCE_CUSTOM.x / 4.0)) + vec2(u, UV.y)) / vec2(4.0, 2.0);
}
void fragment() {
	vec4 s = texture(sheet, suv);
	vec2 f = freed(feet);
	vec3 low = mix(leaf_low, free_low, f.x); vec3 high = mix(leaf_high, free_high, f.x);
	vec3 leaf = mix(low, high, clamp((s.r - 0.4) / 0.6, 0.0, 1.0)) * (0.85 + 0.3 * tint);
	vec3 bud = mix(flower, free_flower, f.x) * (0.45 + 0.6 * s.r);
	vec3 c = mix(leaf, bud, step(0.5, s.g));
	if (kind > 5.5 && kind < 6.5) { c = mix(vec3(0.16, 0.12, 0.13), vec3(0.42, 0.07, 0.20), step(0.5, s.g)) * (0.5 + 0.7 * s.r); }
	c = mix(ink, c, smoothstep(0.15, 0.32, s.r));
	c *= sky_light(feet, f.x);
	c += c * flash_color * flash * 2.0 + (free_flower * 0.6 + 0.2) * f.y * 0.8;
	ALBEDO = aired(c, length(VERTEX));
	ALPHA = s.a; ALPHA_SCISSOR_THRESHOLD = 0.5;
}
