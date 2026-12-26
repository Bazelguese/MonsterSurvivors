// Il cielo di notte della radura, su una sfera attorno alla scena: luna con
// l'alone, stelle, nuvole. Non è un cielo di Godot, che ricalcolerebbe i
// riflessi a ogni fotogramma.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/duel_noise.gdshaderinc"

uniform vec3 moon = vec3(0.8, 0.35, -0.6);
// Quanto è rosso (il boss attacca, o è sotto metà vita).
uniform float rage = 0.0;
// Quanto è buio (il boss prepara l'attacco speciale).
uniform float dark = 0.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 eye = normalize(world - CAMERA_POSITION_WORLD);
	float high = max(eye.y, 0.0);
	vec3 color = mix(vec3(0.40, 0.19, 0.60), vec3(0.13, 0.09, 0.33), smoothstep(0.0, 0.28, high));
	color = mix(color, vec3(0.035, 0.03, 0.12), smoothstep(0.2, 0.8, high));
	float angle = atan(eye.z, eye.x);
	vec2 grid = vec2(angle * 46.0, eye.y * 60.0);
	float star = step(0.965, grain(floor(grid))) * smoothstep(0.22, 0.0, length(fract(grid) - 0.5));
	color += vec3(0.8, 0.8, 1.0) * star * (0.4 + 0.6 * sin(TIME * 2.0 + grain(floor(grid)) * 30.0)) * smoothstep(0.08, 0.3, high);
	float toward = dot(eye, normalize(moon));
	float disc = smoothstep(0.9905, 0.9912, toward);
	color += vec3(0.42, 0.28, 0.75) * pow(max(toward, 0.0), 38.0) * 0.75 + vec3(0.55, 0.4, 0.85) * pow(max(toward, 0.0), 220.0) * 0.5;
	color = mix(color, mix(vec3(0.93, 0.89, 1.0), vec3(0.78, 0.70, 0.95), smoothstep(0.45, 0.75, blotch(eye.xy * 26.0))), disc);
	float cloud = blotch(vec2(angle * 5.0 + TIME * 0.02, high * 22.0)) * 0.6 + blotch(vec2(angle * 13.0 + TIME * 0.03, high * 46.0)) * 0.4;
	cloud = smoothstep(0.52, 0.8, cloud) * smoothstep(0.02, 0.12, high) * smoothstep(0.6, 0.25, high);
	color = mix(color, vec3(0.20, 0.12, 0.36) + vec3(0.35, 0.25, 0.5) * pow(max(toward, 0.0), 20.0), cloud * 0.75);
	// Rosso: la luce resta, il colore no; la luna diventa di sangue.
	float light = dot(color, vec3(0.35, 0.4, 0.25));
	vec3 blood = light * mix(vec3(1.35, 0.17, 0.32), vec3(1.25, 0.5, 0.38), disc) + vec3(0.02, 0.0, 0.01);
	color = mix(color, blood, rage);
	color *= 1.0 - dark * 0.8;
	ALBEDO = pow(color, vec3(1.25));
}
