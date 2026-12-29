shader_type spatial;
render_mode unshaded, cull_back;
// Il domatore sul lago delle domande: il tessuto di sempre, quasi tutto in ombra, con la luna che gli
// accende i bordi. Finché non ha scelto la sciarpa non la porta: bare la toglie, e dov'è lo dice il
// confronto col foglio di un'altra sciarpa (other_cloth). Numeri: LakeConfig.

uniform sampler2D cloth : source_color, filter_nearest_mipmap;
uniform sampler2D other_cloth : source_color, filter_nearest;
uniform float bare = 0.0;
uniform vec3 light_from = vec3(-0.6, 0.8, 0.25);
uniform vec3 tone_dark : source_color = vec3(0.24, 0.29, 0.38);
uniform vec3 tone_middle : source_color = vec3(0.42, 0.48, 0.58);
uniform vec3 tone_light : source_color = vec3(0.72, 0.78, 0.86);
uniform float step_low = 0.42;
uniform float step_high = 0.72;
uniform float step_soft = 0.16;
uniform vec3 moon_direction = vec3(-0.09, 0.4, -1.0);
uniform vec3 rim_color : source_color = vec3(0.66, 0.74, 0.80);
uniform float rim_strength = 2.0;
uniform float rim_from = 0.2;
uniform float dim = 1.0;
// Solo nel riflesso: gli occhi diventano rossi (chi non ama nessuno).
uniform float red_eyes = 0.0;
// Chi si vede solo nel riflesso: la persona amata, corrotta. La sciarpa è quella che lui ha scelto
// (own_sheet: il suo foglio, la sciarpa sta nello stesso posto).
uniform float lost = 0.0;
uniform float there = 1.0;
// Dove sono i suoi occhi nel foglio: il centro del primo e del secondo.
uniform vec4 eye_spots = vec4(-1.0);
// Quanto è grande il foglio e quanto è largo e alto mezzo occhio, in pixel.
uniform vec2 sheet_pixels = vec2(2048.0, 1024.0);
uniform vec2 eye_pixels = vec2(4.8, 2.1);
uniform float clock = 0.0;
uniform sampler2D own_sheet : source_color, filter_nearest_mipmap;

#include "res://shaders/duel_noise.gdshaderinc"

void fragment() {
	vec4 paint = texture(cloth, UV);
	bool is_scarf = distance(textureLod(cloth, UV, 0.0).rgb, texture(other_cloth, UV).rgb) > 0.02;
	if (lost > 0.5) {
		vec3 at = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		// Arriva come fumo, dai piedi in su.
		if (blotches(at.xy * 7.0 + vec2(at.z * 3.0, -clock * 0.7)) * 0.34 + grain(FRAGCOORD.xy) * 0.26 + at.y * 0.22 > there) {
			discard;
		}
		if (is_scarf) {
			paint = texture(own_sheet, UV);
		}
	}
	if (bare > 0.5 && is_scarf) {
		discard;
	}
	vec3 n = normalize(NORMAL);
	float lit = dot(n, normalize(light_from)) * 0.5 + 0.5;
	vec3 tone = mix(tone_dark, tone_middle, smoothstep(step_low - step_soft, step_low + step_soft, lit));
	tone = mix(tone, tone_light, smoothstep(step_high - step_soft, step_high + step_soft, lit));
	// Il tessuto dice anche cosa brilla da solo: gli occhi nel cappuccio (alfa a metà).
	float glows = 1.0 - step(0.75, paint.a);
	vec3 flat_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float edge = min(1.0 - min(abs(dot(n, normalize(VIEW))), 1.0), 1.3 - abs(dot(flat_n, normalize(VIEW))));
	float moonlit = clamp(dot(n, normalize((VIEW_MATRIX * vec4(moon_direction, 0.0)).xyz)) * 1.4, 0.0, 1.0);
	vec3 color = paint.rgb * tone + rim_color * rim_strength * moonlit * smoothstep(rim_from, 1.0, edge) * (0.3 + paint.rgb * 1.4);
	if (lost > 0.5 && !is_scarf) {
		// La stessa corruzione dell'orda: viola a tre toni, un velo che si muove piano, il bordo lilla.
		float veil = blotches(SCREEN_UV * vec2(16.0, 9.0) * 1.6 + clock * vec2(0.10, 0.16));
		float fold = dot(paint.rgb, vec3(0.4, 0.5, 0.3)) * 1.1 + lit * 0.35 + (veil - 0.5) * 0.5;
		color = mix(vec3(0.010, 0.004, 0.022), vec3(0.080, 0.040, 0.165), smoothstep(0.12, 0.42, fold));
		color = mix(color, vec3(0.27, 0.19, 0.47), smoothstep(0.42, 0.75, fold));
		color += vec3(0.34, 0.22, 0.68) * smoothstep(0.35, 1.0, edge) * 0.8;
	}
	vec3 shine = paint.rgb;
	if (lost > 0.5) {
		// Occhi rossi, inclinati verso il naso, con un po' di brace attorno.
		vec2 one = (UV - eye_spots.xy) * sheet_pixels;
		vec2 two = (UV - eye_spots.zw) * sheet_pixels * vec2(-1.0, 1.0);
		vec2 off = dot(one, one) < dot(two, two) ? one : two;
		off.y -= off.x * 0.35;
		float near = length(off / eye_pixels);
		glows = smoothstep(1.35, 0.9, near);
		color += vec3(0.55, 0.02, 0.02) * exp(-near * 1.1);
	}
	if (lost > 0.5 || (CAMERA_POSITION_WORLD.y < 0.0 && red_eyes > 0.0)) {
		shine = mix(shine, vec3(1.6, 0.05, 0.03), lost > 0.5 ? 1.0 : red_eyes);
	}
	ALBEDO = mix(color * dim, shine, glows);
}
