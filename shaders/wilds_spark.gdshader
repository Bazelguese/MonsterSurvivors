shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, world_vertex_coords, blend_add, depth_draw_never;
#include "res://shaders/wilds.gdshaderinc"
// Le lucciole della notte nel Bosco (WildsGlimmer): sempre le stesse, ripetute attorno al domatore. Dati di
// ognuna (INSTANCE_CUSTOM): dove sta nel riquadro (x, z), quanto in alto, la sua sorte.
uniform vec3 cam_right = vec3(1, 0, 0);
uniform vec3 cam_up = vec3(0, 1, 0);
uniform vec2 walker = vec2(0.0);
uniform vec3 tone : source_color = vec3(1.0);
uniform float tile = 90.0;
uniform float size = 0.4;
uniform vec2 heights = vec2(0.5, 3.0);
varying flat float lit;

void vertex() {
	float luck = INSTANCE_CUSTOM.w * 40.0;
	vec2 p = walker + (fract(INSTANCE_CUSTOM.xy - walker / tile) - 0.5) * tile;
	float inside = smoothstep(0.5, 0.40, max(abs(p.x - walker.x), abs(p.y - walker.y)) / tile);
	vec3 at = vec3(p.x, ground_at(p) + mix(heights.x, heights.y, INSTANCE_CUSTOM.z), p.y) + vec3(sin(clock * 0.5 + luck), sin(clock * 0.8 + luck * 2.0) * 0.5, cos(clock * 0.4 + luck * 1.7)) * 0.8;
	float woods = step(0.5, textureLod(lands_map, map_uv(p), 0.0).r);
	// Si accendono e si spengono piano, ognuna per conto suo; sulla terra malata non ce ne sono.
	lit = smoothstep(-0.35, 0.5, sin(clock * 1.1 + luck * 3.0)) * inside * woods * (1.0 - sickness(p, 5.0).x) * dream * storm_light(p);
	VERTEX = at + (cam_right * (UV.x - 0.5) + cam_up * (0.5 - UV.y)) * size * (0.7 + 0.6 * fract(luck)) * step(0.01, lit);
}

void fragment() {
	float d = length(floor((UV - 0.5) * 14.0 + 0.5) / 7.0);
	ALBEDO = tone * lit * (step(d, 0.22) * 1.6 + 0.26 * step(d, 0.55) + 0.14 * step(d, 0.95));
}
