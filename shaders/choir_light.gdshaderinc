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

vec3 choir_lit(vec3 paint, vec3 n, vec3 view, mat4 to_view) {
	float lit = dot(n, normalize(light_from)) * 0.5 + 0.5;
	vec3 tone = mix(tone_dark, tone_middle, smoothstep(steps.x, steps.y, lit));
	tone = mix(tone, tone_light, smoothstep(steps.z, steps.w, lit));
	vec3 moon = normalize((to_view * vec4(moon_direction, 0.0)).xyz);
	float edge = smoothstep(rim_from, 1.0, 1.0 - clamp(dot(n, view), 0.0, 1.0));
	return paint * tone + rim_color * rim_strength * clamp(dot(n, moon) * 1.4, 0.0, 1.0) * edge * (0.06 + paint * 1.2);
}
