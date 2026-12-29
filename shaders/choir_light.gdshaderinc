// La luce del Coro, uguale per stoffa e maschere: tre toni morbidi, il lato in ombra che affonda nel
// viola e la luna dietro che accende i bordi. Nessuna luce di Godot. Numeri: data/config/choir_model.tres.

uniform vec3 light_from = vec3(-0.6, 0.75, 0.45);
uniform vec3 tone_dark = vec3(1.0);
uniform vec3 tone_middle = vec3(1.0);
uniform vec3 tone_light = vec3(1.0);
uniform vec4 steps = vec4(0.25, 0.6, 0.55, 0.92);
uniform vec3 moon_direction = vec3(0.7, 0.2, -0.7);
uniform vec3 rim_color = vec3(1.0);
uniform float rim_strength = 0.0;
uniform float rim_from = 0.35;

// Le stesse cose che sanno fare le altre figure del duello: tinta, lampo del colpo, sparire a quadretti, la
// luce degli effetti, gli occhi che brillano di più.
uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 flash_color = vec3(1.0);
uniform float flash = 0.0;
// Il lampo si accende solo attorno a questo punto del mondo, largo w (0 = dappertutto): nella tana è così
// grande che tutto acceso sbianca lo schermo.
uniform vec4 flash_at = vec4(0.0);
uniform float gone = 0.0;
uniform float eye_glow = 1.0;

#include "res://shaders/duel_light.gdshaderinc"

// Nella tana copre chi gli finisce sotto o dietro: attorno a questo punto del mondo (xyz) si apre una finestra
// larga w, a quadretti. w = 0: mai.
uniform vec4 window = vec4(0.0);
// Fin dove si apre: quanto oltre quel punto (sotto zero = si ferma prima).
uniform float window_past = -0.5;

// at = il punto, visto dalla telecamera (VERTEX).
float choir_open(vec3 at, mat4 to_view) {
	if (window.w <= 0.0) {
		return 0.0;
	}
	vec3 there = (to_view * vec4(window.xyz, 1.0)).xyz;
	float far = length(there);
	float along = dot(at, there / far);
	if (along > far + window_past || along <= 0.0) {
		return 0.0;
	}
	float off = length(at - there / far * along) * far / along;
	return 0.94 * (1.0 - smoothstep(window.w * 0.6, window.w, off));
}

bool choir_gone(vec2 pixel, vec3 at, mat4 to_view) {
	float share = max(gone, choir_open(at, to_view));
	return share > 0.0 && fract(52.9829189 * fract(dot(floor(pixel * 0.5), vec2(0.06711056, 0.00583715)))) < share;
}

// Il colore finito, con quello che gli succede nel duello. burst = la luce degli effetti lì.
vec3 choir_shown(vec3 color, vec3 paint, vec3 burst, vec3 at, mat4 to_view) {
	float struck = clamp(flash, 0.0, 1.0);
	if (struck > 0.0 && flash_at.w > 0.0) {
		struck *= 1.0 - smoothstep(flash_at.w * 0.5, flash_at.w, length(at - (to_view * vec4(flash_at.xyz, 1.0)).xyz));
	}
	return mix((color + burst * (0.25 + paint * 1.4)) * tint.rgb, flash_color, struck);
}

vec3 choir_lit(vec3 paint, vec3 n, vec3 view, mat4 to_view) {
	float lit = dot(n, normalize(light_from)) * 0.5 + 0.5;
	vec3 tone = mix(tone_dark, tone_middle, smoothstep(steps.x, steps.y, lit));
	tone = mix(tone, tone_light, smoothstep(steps.z, steps.w, lit));
	vec3 moon = normalize((to_view * vec4(moon_direction, 0.0)).xyz);
	float edge = smoothstep(rim_from, 1.0, 1.0 - clamp(dot(n, view), 0.0, 1.0));
	return paint * tone + rim_color * rim_strength * clamp(dot(n, moon) * 1.4, 0.0, 1.0) * edge * (0.06 + paint * 1.2);
}
