shader_type spatial;
render_mode unshaded, cull_back;
// Il domatore in 3D nel duello: lo stesso tessuto della partita (tamer_model), ma di notte: buio,
// con la luna dietro il boss che gli accende i bordi, e gli scoppi che lo illuminano dalla loro
// parte. Colori e soglie: data/config/tamer_model_duel.tres. Come le altre figure (duel_actor)
// ha tinta, lampo e sparizione.

#include "res://shaders/duel_light.gdshaderinc"

uniform sampler2D cloth : source_color, filter_nearest_mipmap;
// Da dove arriva il poco chiarore, visto da chi guarda.
uniform vec3 light_from = vec3(-0.45, 0.75, 0.5);
uniform vec3 tone_dark : source_color = vec3(1.0);
uniform vec3 tone_middle : source_color = vec3(1.0);
uniform vec3 tone_light : source_color = vec3(1.0);
uniform float step_low = 0.4;
uniform float step_high = 0.7;
uniform float step_soft = 0.02;
// La luna: dove sta nel mondo, di che colore, quanto e da dove comincia il filo di luce.
uniform vec3 moon_direction = vec3(0.7, 0.2, -0.7);
uniform vec3 rim_color : source_color = vec3(1.0);
uniform float rim_strength = 0.0;
uniform float rim_from = 0.7;

uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 flash_color = vec3(1.0);
uniform float flash = 0.0;
// Quanto è sparito (0-1): si sgrana a puntini, come le altre figure.
uniform float gone = 0.0;

varying flat vec3 glow;

void vertex() {
	glow = light_at(MODEL_MATRIX[3].xz);
}

void fragment() {
	if (gone > 0.0 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy * 0.5), vec2(0.06711056, 0.00583715)))) < gone) {
		discard;
	}
	vec3 n = normalize(NORMAL);
	float lit = dot(n, normalize(light_from)) * 0.5 + 0.5;
	vec3 tone = mix(tone_dark, tone_middle, smoothstep(step_low - step_soft, step_low + step_soft, lit));
	tone = mix(tone, tone_light, smoothstep(step_high - step_soft, step_high + step_soft, lit));
	vec4 paint = texture(cloth, UV);
	// Il tessuto dice anche cosa brilla da solo: gli occhi nel cappuccio (alfa a metà).
	float glows = 1.0 - step(0.75, paint.a);
	vec3 color = paint.rgb * mix(tone, vec3(1.0), glows);
	vec3 moon = normalize((VIEW_MATRIX * vec4(moon_direction, 0.0)).xyz);
	// Come in tamer_model: una falda di faccia non è un bordo.
	vec3 flat_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float edge = min(1.0 - min(abs(dot(n, normalize(VIEW))), 1.0), 1.3 - abs(dot(flat_n, normalize(VIEW))));
	edge = smoothstep(rim_from, 1.0, edge);
	float moonlit = clamp(dot(n, moon) * 1.4, 0.0, 1.0);
	// Il filo prende un po' del colore della stoffa, se no una falda vista di taglio diventa bianca.
	color += (rim_color * rim_strength * moonlit * edge * (0.3 + paint.rgb * 1.4) + glow * (0.25 + paint.rgb * 2.0) * (0.3 + 0.7 * edge)) * (1.0 - glows);
	ALBEDO = mix(color * tint.rgb, flash_color, clamp(flash, 0.0, 1.0));
}
