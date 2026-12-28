shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, world_vertex_coords, blend_add, depth_draw_never;
#include "res://shaders/wilds.gdshaderinc"
// I raggi di luna fra le chiome (WildsGlimmer): strisce stese lungo la luce, ripetute attorno al domatore. Cadono
// solo all'orlo delle ombre degli alberi, e mai addosso a lui. Dati (INSTANCE_CUSTOM): dove (x, z), sorte, larghezza.
uniform vec2 walker = vec2(0.0);
uniform vec3 tone : source_color = vec3(1.0);
uniform float tile = 130.0;
uniform float size = 15.0;
uniform vec2 widths = vec2(1.6, 4.8);
varying flat float lit;
varying flat float luck;
varying vec3 wp;

void vertex() {
	luck = INSTANCE_CUSTOM.z;
	vec2 p = walker + (fract(INSTANCE_CUSTOM.xy - walker / tile) - 0.5) * tile;
	vec2 uv = map_uv(p);
	float under = textureLod(light_map, uv, 0.0).b;
	float away = distance(p, walker);
	lit = smoothstep(0.02, 0.12, under) * smoothstep(0.62, 0.45, under) * smoothstep(7.0, 14.0, away) * smoothstep(0.5, 0.40, max(abs(p.x - walker.x), abs(p.y - walker.y)) / tile);
	lit *= step(0.5, textureLod(lands_map, uv, 0.0).r) * (1.0 - sickness(p, 9.0).x) * dream * storm_light(p) * (0.75 + 0.25 * sin(clock * 0.4 + luck * 30.0));
	vec3 foot = vec3(p.x, ground_at(p), p.y);
	vec3 side = normalize(cross(sun_way, foot - CAMERA_POSITION_WORLD));
	wp = foot + sun_way * (1.0 - UV.y) * size + side * (UV.x - 0.5) * mix(widths.x, widths.y, INSTANCE_CUSTOM.w) * step(0.01, lit);
	VERTEX = wp;
}

void fragment() {
	float up = 1.0 - UV.y;
	float edge = smoothstep(1.0, 0.75, abs(UV.x - 0.5) * 2.0) * (0.6 + 0.4 * step(0.45, fract(UV.x * 3.0 + luck * 5.0)));
	ALBEDO = tone * lit * edge * smoothstep(0.0, 0.05, up) * pow(1.0 - up, 1.3) * smoothstep(4.0, 12.0, distance(wp, CAMERA_POSITION_WORLD));
}
