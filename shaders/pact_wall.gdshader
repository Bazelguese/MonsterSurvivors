shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
// Il patto: subito dietro alle figure, dalla parte libera dello strappo, il luogo diventa un fondale a raggi nei colori
// del suo elemento. In basso sfuma nel terreno a puntini. Conta quanto una cosa è più lontana delle figure, non dove sta
// il foglio: così anche una pietra che sta subito dietro a loro diventa fondale.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
// Dove stanno le figure, verso dove è il fondo, e da quanto più indietro comincia.
uniform vec3 place = vec3(0.0);
uniform vec3 away = vec3(0.0, 0.0, -1.0);
uniform float from = 0.3;
uniform float force = 1.0;
uniform vec3 deep : source_color = vec3(0.3, 0.2, 0.0);
uniform vec3 mid : source_color = vec3(0.6, 0.4, 0.0);
uniform vec3 light : source_color = vec3(1.0, 0.8, 0.2);
uniform vec2 heart = vec2(860.0, 430.0);
uniform float clock = 0.0;
#include "res://shaders/torn.gdshaderinc"

const float DOTS[16] = { 0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0 };

void fragment() {
	vec2 full = SCREEN_UV * vec2(1920.0, 1080.0);
	ivec2 cell = ivec2(full / 3.0) % 4;
	float grain = (DOTS[cell.y * 4 + cell.x] + 0.5) / 16.0;
	if (!torn_free(SCREEN_UV)) {
		discard;
	}
	vec4 seen = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, texture(depth_map, SCREEN_UV).r) * 2.0 - 1.0, 1.0);
	vec3 off = (INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz - place;
	float behind = dot(off, away) - from;
	if (behind < 0.0 || smoothstep(0.0, 2.2, behind + max(off.y - 0.15, 0.0) * 4.0) < grain) {
		discard;
	}
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float l = clamp(dot(c, vec3(0.299, 0.587, 0.114)) * 3.2, 0.0, 1.0);
	vec2 way = floor(full / 3.0) * 3.0 - heart;
	float ray = fract(atan(way.y, way.x) / TAU * 11.0 + clock * 0.02);
	float band = smoothstep(0.42, 0.5, ray) * (1.0 - smoothstep(0.92, 1.0, ray));
	vec3 duo = mix(mix(deep * 0.75, mid, l), mix(mid, light, l), step(grain, band * 0.62));
	ALBEDO = mix(c, duo, 0.86);
	ALPHA = force;
}
