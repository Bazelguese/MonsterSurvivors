shader_type spatial;
render_mode unshaded, cull_back;
// Il boss in 3D e la creatura nella sua gabbia: il tessuto dipinto a pixel, il lato in ombra che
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
// Quanto brillano gli occhi (nel tessuto: alfa 0).
uniform vec3 eye_boost = vec3(1.0);

void fragment() {
	vec3 n = normalize(NORMAL);
	float lit = dot(n, normalize(light_from)) * 0.5 + 0.5;
	vec3 tone = mix(tone_dark, tone_middle, smoothstep(steps.x, steps.y, lit));
	tone = mix(tone, tone_light, smoothstep(steps.z, steps.w, lit));
	vec4 paint = texture(cloth, UV);
	float glows = 1.0 - step(0.5, paint.a);
	vec3 moon = normalize((VIEW_MATRIX * vec4(moon_direction, 0.0)).xyz);
	float edge = smoothstep(rim_from, 1.0, 1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0));
	float moonlit = clamp(dot(n, moon) * 1.4, 0.0, 1.0);
	// Il filo prende il colore di quello che tocca, se no la stoffa vista di taglio diventa bianca.
	vec3 rim = rim_color * rim_strength * moonlit * edge * (0.06 + paint.rgb * 1.2);
	ALBEDO = paint.rgb * mix(tone, eye_boost, glows) + rim * (1.0 - glows);
}
