shader_type spatial;
render_mode unshaded, cull_back;
// Il boss in 3D: il tessuto dipinto a pixel, il lato in ombra che
// affonda nel buio e la luna dietro che accende i bordi. Nessuna luce di Godot, come il resto del
// gioco. Numeri: data/config/boss_model.tres.

uniform sampler2D cloth : source_color, filter_nearest_mipmap;
// Da dove arriva il chiarore, visto da chi guarda.
uniform vec3 light_from = vec3(-0.6, 0.75, 0.45);
uniform vec3 tone_dark = vec3(1.0);
uniform vec3 tone_middle = vec3(1.0);
uniform vec3 tone_light = vec3(1.0);
// Dove si passa da un tono all'altro: dallo scuro al medio (x, y), dal medio al chiaro (z, w).
uniform vec4 steps = vec4(0.25, 0.6, 0.55, 0.92);
// La luna: dove sta nel mondo, di che colore, quanto, e da dove comincia il filo di luce.
uniform vec3 moon_direction = vec3(0.7, 0.2, -0.7);
uniform vec3 rim_color = vec3(1.0);
uniform float rim_strength = 0.0;
uniform float rim_from = 0.35;
// Quanto brillano gli occhi (nel tessuto: alfa 0 quelli del volto, da 40 a 88 quelli nella gabbia,
// uno ogni 8 nell'ordine in cui si spengono), e quante volte di più adesso.
uniform vec3 eye_boost = vec3(1.0);
uniform float eye_glow = 1.0;
// Quanti occhi si sono spenti: prima i sette della gabbia, poi i due del volto. E quanto si è
// disfatta la massa (0-1).
uniform float eyes_out = 0.0;
uniform float cage_gone = 0.0;
// La massa nella gabbia (alfa fra mezzo e otto decimi) che si accende: quanto, di che colore, dov'è
// nel mondo e fin dove rischiara le costole.
uniform float cage_glow = 0.0;
uniform vec3 cage_color = vec3(0.6, 0.2, 1.0);
uniform vec3 cage_at = vec3(0.0);
uniform float cage_reach = 2.0;

// Le mani che stanno per colpire si accendono: dove sono nel mondo (xyz), quanto (w), di che colore e
// fin dove risale la luce sul braccio.
uniform vec4 menace_a = vec4(0.0);
uniform vec4 menace_b = vec4(0.0);
uniform vec3 menace_color = vec3(1.0, 0.2, 0.12);
uniform float menace_reach = 2.0;

// Le stesse cose che sanno fare le altre figure del duello (duel_actor): tinta, lampo, sparizione,
// e la luce degli scoppi.
uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 flash_color = vec3(1.0);
uniform float flash = 0.0;
uniform float gone = 0.0;

#include "res://shaders/duel_light.gdshaderinc"

varying vec3 glow;

float chance(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float menaced(vec4 hand, mat4 view, vec3 place) {
	float near = 1.0 - smoothstep(0.35, 1.0, length((view * vec4(hand.xyz, 1.0)).xyz - place) / menace_reach);
	return near * hand.w;
}

void vertex() {
	// Il corpo è grande: ogni parte prende la luce di dove sta.
	glow = light_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz);
}

void fragment() {
	if (gone > 0.0 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy * 0.5), vec2(0.06711056, 0.00583715)))) < gone) {
		discard;
	}
	vec3 n = normalize(NORMAL);
	float lit = dot(n, normalize(light_from)) * 0.5 + 0.5;
	vec3 tone = mix(tone_dark, tone_middle, smoothstep(steps.x, steps.y, lit));
	tone = mix(tone, tone_light, smoothstep(steps.z, steps.w, lit));
	vec4 paint = texture(cloth, UV);
	float glows = 1.0 - step(0.5, paint.a);
	float inside = step(0.12, paint.a) * (1.0 - step(0.8, paint.a));
	vec3 moon = normalize((VIEW_MATRIX * vec4(moon_direction, 0.0)).xyz);
	float edge = smoothstep(rim_from, 1.0, 1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0));
	float moonlit = clamp(dot(n, moon) * 1.4, 0.0, 1.0);
	// Il filo prende il colore di quello che tocca, se no la stoffa vista di taglio diventa bianca.
	vec3 rim = rim_color * rim_strength * moonlit * edge * (0.06 + paint.rgb * 1.2);
	vec3 to_cage = (VIEW_MATRIX * vec4(cage_at, 1.0)).xyz - VERTEX;
	float near = 1.0 - smoothstep(0.0, cage_reach, length(to_cage));
	float faces = clamp(dot(n, normalize(to_cage)) * 0.7 + 0.45, 0.0, 1.0);
	vec3 cast = cage_color * cage_glow * mix(near * near * faces * (0.08 + paint.rgb * 1.5), (0.05 + paint.rgb * 3.4) * (0.45 + 0.55 * tone), inside);
	// Gli occhi: spento uno, resta un buco nero.
	float order = paint.a < 0.12 ? 7.0 : floor((paint.a * 255.0 - 40.0) / 8.0 + 0.5);
	float awake = 1.0 - smoothstep(order + 0.3, order + (paint.a < 0.12 ? 2.0 : 1.0), eyes_out);
	// Accendendosi cresce solo il rosso: tutti e tre i colori insieme li farebbero diventare gialli.
	vec3 eye = paint.rgb * eye_boost * vec3(1.0, 0.55, 0.55) * awake;
	eye.r *= (1.0 + inside * cage_glow) * mix(1.0, eye_glow, 0.35);
	// La massa se ne va a grumi, orlati di luce; i suoi occhi spenti vanno con lei.
	vec3 ember = vec3(0.0);
	if (inside > 0.5 && cage_gone > 0.0) {
		vec2 at = floor(UV * vec2(textureSize(cloth, 0)) / 2.0);
		float lasts = 0.12 + 0.86 * (0.55 * chance(floor(at / 5.0)) + 0.45 * chance(at));
		if (lasts < cage_gone && (glows < 0.5 || awake < 0.5) || cage_gone >= 0.999) {
			discard;
		}
		ember = cage_color * 1.5 * (1.0 - smoothstep(0.0, 0.14, lasts - cage_gone)) * (1.0 - glows);
	}
	// Le nocche in luce più chiare delle pieghe: la mano deve restare una mano, non una macchia.
	float menace = max(menaced(menace_a, VIEW_MATRIX, VERTEX), menaced(menace_b, VIEW_MATRIX, VERTEX)) * (1.0 - inside);
	cast += menace_color * menace * (0.10 + paint.rgb * 2.6) * (0.35 + 0.65 * smoothstep(0.2, 0.85, lit) + 0.7 * edge);
	vec3 burst = glow * (0.25 + paint.rgb * 2.0) * (0.3 + 0.7 * edge);
	vec3 color = mix(paint.rgb * tone + rim + cast + burst + ember, eye, glows);
	ALBEDO = mix(color * tint.rgb, flash_color, clamp(flash, 0.0, 1.0));
}
