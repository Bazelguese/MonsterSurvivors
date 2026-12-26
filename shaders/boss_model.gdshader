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
// Quanto brillano gli occhi (nel tessuto: alfa 0 quelli del volto, un quarto quelli nella gabbia).
uniform vec3 eye_boost = vec3(1.0);
// La massa nella gabbia (alfa fra mezzo e otto decimi) che si accende: quanto, di che colore, dov'è
// nel mondo e fin dove rischiara le costole.
uniform float cage_glow = 0.0;
uniform vec3 cage_color = vec3(0.6, 0.2, 1.0);
uniform vec3 cage_at = vec3(0.0);
uniform float cage_reach = 2.0;

void fragment() {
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
	ALBEDO = paint.rgb * mix(tone, eye_boost * (1.0 + inside * cage_glow), glows) + (rim + cast) * (1.0 - glows);
}
