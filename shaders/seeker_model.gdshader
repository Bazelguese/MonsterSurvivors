shader_type spatial;
render_mode unshaded, cull_back;
// Il Cercatore: come gli altri boss (padrone_model.gdshader), il tessuto dipinto a pixel, il lato in ombra
// che affonda nel buio e il filo di luce della luna. In più il buio della pancia: collo, testa e guinzaglio
// (UV2.x = 1), entrandoci, si scuriscono e poi spariscono. Numeri: data/config/seeker_model.tres.

uniform sampler2D cloth : source_color, filter_nearest_mipmap;
// Da dove arriva il chiarore, visto da chi guarda.
uniform vec3 light_from = vec3(-0.6, 0.75, 0.45);
uniform vec3 tone_dark = vec3(1.0);
uniform vec3 tone_middle = vec3(1.0);
uniform vec3 tone_light = vec3(1.0);
// Dove si passa da un tono all'altro: dallo scuro al medio (x, y), dal medio al chiaro (z, w).
uniform vec4 steps = vec4(0.25, 0.6, 0.55, 0.92);
uniform vec3 moon_direction = vec3(0.7, 0.2, -0.7);
uniform vec3 rim_color = vec3(1.0);
uniform float rim_strength = 0.0;
uniform float rim_from = 0.35;
// Quanto brillano gli occhi (alfa 0 nel tessuto), e quante volte di più adesso.
uniform vec3 eye_boost = vec3(1.0);
uniform float eye_glow = 1.0;
// Quanti occhi sono già spenti: nel tessuto l'alfa di ognuno è il suo turno, a passi di 5 (EYE_STEP di tools/seeker_paint.py).
uniform float eyes_out = 0.0;
// La parte che minaccia (mano o muso, nel mondo) e quella che si sta caricando in gola: w = quanto si accendono.
uniform vec4 menace_a = vec4(0.0);
uniform vec4 menace_b = vec4(0.0);
uniform vec3 menace_color = vec3(1.0, 0.2, 0.12);
uniform float menace_reach = 1.0;

// Le stesse cose che sanno fare le altre figure del duello.
uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 flash_color = vec3(1.0);
uniform float flash = 0.0;
uniform float gone = 0.0;

// La pancia: dal corpo in posa alle sue mezze misure (x, y = 1 sul bordo; z in avanti, in unità del modello).
uniform mat4 gut = mat4(1.0);
// Da che profondità comincia il buio, e dove non si vede più niente.
uniform vec2 gut_dark = vec2(0.1, -0.2);

#include "res://shaders/duel_light.gdshaderinc"

varying vec3 glow;
varying vec3 inside;

float menaced(vec4 spot, mat4 view, vec3 place) {
	float near = 1.0 - smoothstep(0.35, 1.0, length((view * vec4(spot.xyz, 1.0)).xyz - place) / menace_reach);
	return near * spot.w;
}

void vertex() {
	glow = light_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz);
	// Chi non entra nella pancia resta sempre davanti al buio.
	inside = UV2.x > 0.5 ? (gut * vec4(VERTEX, 1.0)).xyz : vec3(0.0, 0.0, 9.0);
}

void fragment() {
	if (gone > 0.0 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy * 0.5), vec2(0.06711056, 0.00583715)))) < gone) {
		discard;
	}
	vec4 paint = texture(cloth, UV);
	float shown = length(inside.xy) < 1.9 ? smoothstep(gut_dark.y, gut_dark.x, inside.z) : 1.0;
	if (shown <= 0.0) {
		discard;
	}
	vec3 n = normalize(NORMAL);
	float lit = dot(n, normalize(light_from)) * 0.5 + 0.5;
	vec3 tone = mix(tone_dark, tone_middle, smoothstep(steps.x, steps.y, lit));
	tone = mix(tone, tone_light, smoothstep(steps.z, steps.w, lit));
	float glows = 1.0 - step(0.5, paint.a);
	vec3 moon = normalize((VIEW_MATRIX * vec4(moon_direction, 0.0)).xyz);
	// Una piega può avere la normale rivolta via da chi guarda pur vedendosi in pieno: lì non è un bordo, niente filo di luce.
	float faced = dot(n, normalize(VIEW));
	float edge = smoothstep(rim_from, 1.0, 1.0 - clamp(faced, 0.0, 1.0)) * smoothstep(-0.08, 0.06, faced);
	vec3 rim = rim_color * rim_strength * clamp(dot(n, moon) * 1.4, 0.0, 1.0) * edge * (0.06 + paint.rgb * 1.2);
	// Accendendosi cresce solo il rosso: tutti e tre i colori insieme li farebbero diventare gialli.
	vec3 eye = paint.rgb * eye_boost * vec3(eye_glow, 0.55, 0.55);
	eye = floor(paint.a * 255.0 / 5.0 + 0.5) < eyes_out ? paint.rgb * vec3(0.10, 0.12, 0.16) : eye;
	float menace = max(menaced(menace_a, VIEW_MATRIX, VERTEX), menaced(menace_b, VIEW_MATRIX, VERTEX));
	rim += menace_color * menace * (0.10 + paint.rgb * 2.6) * (0.35 + 0.65 * smoothstep(0.2, 0.85, lit) + 0.7 * edge);
	vec3 burst = glow * (0.25 + paint.rgb * 2.0) * (0.3 + 0.7 * edge);
	ALBEDO = mix(mix(paint.rgb * tone + rim + burst, eye, glows) * shown * shown * tint.rgb, flash_color, clamp(flash, 0.0, 1.0));
}
