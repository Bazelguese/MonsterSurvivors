shader_type spatial;
render_mode unshaded, cull_back;
// La notte scorsa: il domatore della partita persa. Lo stesso corpo di sempre preso dalla corruzione dell'orda
// (viola a tre toni, un velo che si muove piano, il bordo lilla, gli occhi rossi); la sciarpa resta la sua.
// Come la persona del lago (lake_tamer), ma sul terreno: si forma e si disfa dai suoi piedi in su.

uniform sampler2D cloth : source_color, filter_nearest_mipmap;
// Lo stesso foglio con un'altra sciarpa: dove non sono uguali, è la sciarpa.
uniform sampler2D other_cloth : source_color, filter_nearest;
uniform vec3 light_from = vec3(-0.45, 0.75, 0.5);
// Quanto si è formato (0-1), dove sono i suoi piedi, il tempo del gioco.
uniform float there = 1.0;
uniform float feet = 0.0;
uniform float clock = 0.0;
// Il centro dei due occhi nel foglio, quanto è grande il foglio e mezzo occhio, in pixel.
uniform vec4 eye_spots = vec4(-1.0);
uniform vec2 sheet_pixels = vec2(2048.0, 1024.0);
uniform vec2 eye_pixels = vec2(5.4, 2.6);
uniform vec3 dark : source_color = vec3(0.085, 0.040, 0.150);
uniform vec3 middle : source_color = vec3(0.235, 0.140, 0.365);
uniform vec3 light : source_color = vec3(0.455, 0.345, 0.650);
uniform vec3 rim_color : source_color = vec3(0.760, 0.640, 1.0);
uniform vec3 eye_color : source_color = vec3(1.0, 0.10, 0.08);

#include "res://shaders/duel_noise.gdshaderinc"

void fragment() {
	vec3 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float smoke = blotches(at.xy * 5.0 + vec2(at.z * 3.0, -clock * 0.7)) * 0.40 + grain(floor(FRAGCOORD.xy * 0.5)) * 0.18 + clamp(at.y - feet, 0.0, 2.0) * 0.24;
	if (smoke > there * 1.1) {
		discard;
	}
	vec4 paint = texture(cloth, UV);
	bool is_scarf = distance(textureLod(cloth, UV, 0.0).rgb, texture(other_cloth, UV).rgb) > 0.02;
	vec3 n = normalize(NORMAL);
	float lit = dot(n, normalize(light_from)) * 0.5 + 0.5;
	vec3 flat_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float edge = min(1.0 - min(abs(dot(n, normalize(VIEW))), 1.0), 1.3 - abs(dot(flat_n, normalize(VIEW))));
	vec3 color;
	if (is_scarf) {
		color = paint.rgb * mix(0.62, 1.12, smoothstep(0.35, 0.75, lit));
	} else {
		float veil = blotches(at.xy * 2.2 + clock * vec2(0.10, 0.16));
		float fold = dot(paint.rgb, vec3(0.4, 0.5, 0.3)) * 1.1 + lit * 0.5 + (veil - 0.5) * 0.45;
		color = mix(dark, middle, smoothstep(0.30, 0.52, fold));
		color = mix(color, light, smoothstep(0.66, 0.90, fold));
		color += rim_color * smoothstep(0.45, 1.0, edge) * 0.55;
	}
	// Il fronte che si forma, o si disfa, è acceso.
	color = mix(rim_color, color, smoothstep(0.0, 0.07, there * 1.1 - smoke));
	// Occhi rossi, inclinati verso il naso, con un po' di brace attorno.
	vec2 one = (UV - eye_spots.xy) * sheet_pixels;
	vec2 two = (UV - eye_spots.zw) * sheet_pixels * vec2(-1.0, 1.0);
	vec2 off = dot(one, one) < dot(two, two) ? one : two;
	off.y -= off.x * 0.35;
	float near = length(off / eye_pixels);
	color += eye_color * 0.55 * exp(-near * 1.1);
	ALBEDO = mix(color, eye_color * 1.5, smoothstep(1.35, 0.9, near));
}
