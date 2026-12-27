shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Il cielo del lago delle domande (LakeStage): una luna enorme bassa sull'orizzonte, stelle, nuvole
// sottili. Freddo e quasi senza colore, perché l'unico colore della scena sia la sciarpa.

#include "res://shaders/duel_noise.gdshaderinc"

uniform vec3 moon = vec3(-0.09, 0.105, -1.0);
// Quanto è grande la luna, in radianti.
uniform float moon_size = 0.135;
uniform float clock = 0.0;
// Quanta luce c'è: la luna di chi non ama nessuno si spegne a metà.
uniform float dim = 1.0;

const float TURN = 6.2831853;

varying vec3 world;

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec3 eye = normalize(world);
	float high = abs(eye.y);
	vec3 color = mix(vec3(0.20, 0.255, 0.31), vec3(0.055, 0.082, 0.125), smoothstep(0.0, 0.26, high));
	color = mix(color, vec3(0.012, 0.018, 0.034), smoothstep(0.18, 0.7, high));
	// Il giro del cielo si chiude di fianco, dove nessuna inquadratura guarda: le nuvole lì hanno un taglio.
	float angle = atan(eye.x, -eye.z);
	angle = angle > 1.95 ? angle - TURN : angle;
	vec2 grid = vec2(angle * 70.0, high * 90.0);
	float star = step(0.975, grain(floor(grid))) * smoothstep(0.16, 0.0, length(fract(grid) - 0.5));
	color += vec3(0.64, 0.70, 0.80) * star * (0.35 + 0.65 * sin(clock * 1.6 + grain(floor(grid)) * 30.0)) * smoothstep(0.1, 0.35, high);
	vec3 way = normalize(moon);
	float off = acos(clamp(dot(vec3(eye.x, high, eye.z), way), -1.0, 1.0));
	float disc = smoothstep(moon_size + 0.0015, moon_size - 0.0015, off);
	float around = max(off - moon_size, 0.0);
	color += (vec3(0.26, 0.285, 0.285) * exp(-around * 9.0) + vec3(0.175, 0.165, 0.135) * exp(-around * 45.0)) * (1.0 - disc);
	vec2 face = vec2(angle - atan(way.x, -way.z), high - way.y) / moon_size;
	float seas = smoothstep(0.42, 0.68, blotches(face * 1.7 + 3.1));
	vec3 stone = mix(vec3(0.96, 0.91, 0.79), vec3(0.70, 0.68, 0.62), seas * 0.85);
	stone *= mix(0.80, 1.0, smoothstep(-1.0, 0.6, face.y)) * mix(1.0, 0.86, smoothstep(0.6, 1.0, length(face)));
	color = mix(color, stone, disc);
	float cloud = blotch(vec2(angle * 4.0 + clock * 0.018, high * 34.0)) * 0.6 + blotch(vec2(angle * 11.0 + clock * 0.03, high * 80.0)) * 0.4;
	cloud = smoothstep(0.50, 0.80, cloud) * smoothstep(0.0, 0.05, high) * smoothstep(0.42, 0.12, high);
	color = mix(color, vec3(0.10, 0.125, 0.16) + vec3(0.5, 0.47, 0.40) * exp(-off * 7.0), cloud * 0.72);
	// Un filo di grana: senza, i toni così scuri fanno gli scalini.
	ALBEDO = color * dim + (grain(FRAGCOORD.xy + fract(clock) * 61.0) - 0.5) * 0.0045;
}
