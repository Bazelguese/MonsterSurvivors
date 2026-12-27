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
// La paura: la luna diventa rossa. Il temporale: nuvole, e lampi muti dietro i monti (quanto, e da che parte).
uniform float fear = 0.0;
uniform float storm = 0.0;
uniform float flash = 0.0;
uniform float flash_at = 0.0;

const float TURN = 6.2831853;

varying vec3 world;

float clouds(float angle, float high) {
	return blotch(vec2(angle * 4.0 + clock * 0.018, high * 34.0)) * 0.6 + blotch(vec2(angle * 11.0 + clock * 0.03, high * 80.0)) * 0.4;
}

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec3 eye = normalize(world);
	float high = abs(eye.y);
	vec3 color = mix(vec3(0.20, 0.255, 0.31), vec3(0.055, 0.082, 0.125), smoothstep(0.0, 0.26, high));
	color = mix(color, vec3(0.012, 0.018, 0.034), smoothstep(0.18, 0.7, high));
	float angle = atan(eye.x, -eye.z);
	vec2 grid = vec2(angle * 70.0, high * 90.0);
	float star = step(0.975, grain(floor(grid))) * smoothstep(0.16, 0.0, length(fract(grid) - 0.5));
	color += vec3(0.64, 0.70, 0.80) * star * (0.35 + 0.65 * sin(clock * 1.6 + grain(floor(grid)) * 30.0)) * smoothstep(0.1, 0.35, high);
	vec3 way = normalize(moon);
	float off = acos(clamp(dot(vec3(eye.x, high, eye.z), way), -1.0, 1.0));
	float disc = smoothstep(moon_size + 0.0015, moon_size - 0.0015, off);
	float around = max(off - moon_size, 0.0);
	// Col rosso il cielo attorno si spegne: resta lei.
	color = mix(color, color * vec3(0.62, 0.34, 0.36), fear);
	vec3 halo = mix(vec3(1.0), vec3(1.25, 0.24, 0.13), fear);
	color += halo * (vec3(0.26, 0.285, 0.285) * exp(-around * 9.0) + vec3(0.175, 0.165, 0.135) * exp(-around * 45.0)) * (1.0 - disc);
	vec2 face = vec2(angle - atan(way.x, -way.z), high - way.y) / moon_size;
	float seas = smoothstep(0.42, 0.68, blotches(face * 1.7 + 3.1));
	vec3 stone = mix(vec3(0.96, 0.91, 0.79), vec3(0.70, 0.68, 0.62), seas * 0.85);
	stone *= mix(0.80, 1.0, smoothstep(-1.0, 0.6, face.y)) * mix(1.0, 0.86, smoothstep(0.6, 1.0, length(face)));
	stone = mix(stone, vec3(0.74, 0.085, 0.04) * (0.10 + 1.0 * stone.g), fear);
	color = mix(color, stone, disc);
	// Il giro si chiude dietro le spalle: lì le nuvole di una fine sfumano in quelle dell'altra.
	float cloud = clouds(angle, high);
	float seam = smoothstep(2.2, 3.14159265, angle);
	cloud = seam > 0.0 ? mix(cloud, clouds(angle - TURN, high), seam) : cloud;
	cloud = smoothstep(0.50 - storm * 0.20, 0.80 - storm * 0.16, cloud) * smoothstep(0.0, 0.05, high) * smoothstep(0.42 + storm * 0.35, 0.12 + storm * 0.2, high);
	// Col temporale sono coperte anche le nuvole sopra la testa: si vedono riflesse, guardando in giù.
	vec2 up = eye.xz / max(high, 0.2);
	float roof = storm * smoothstep(0.35, 0.7, high) * smoothstep(0.38, 0.72, blotches(up * 2.6 + clock * vec2(0.05, 0.02)));
	cloud = max(cloud, roof);
	vec3 puff = mix(vec3(0.10, 0.125, 0.16), vec3(0.055, 0.072, 0.105), storm) + halo * vec3(0.5, 0.47, 0.40) * exp(-off * 7.0) * (1.0 - storm * 0.55);
	puff += vec3(0.05, 0.065, 0.10) * roof;
	color = mix(color, puff, cloud * mix(0.72, 0.9, storm));
	float aside = mod(angle - flash_at + 3.14159265, TURN) - 3.14159265;
	color += vec3(0.70, 0.80, 1.05) * flash * exp(-aside * aside * 2.6) * exp(-high * 3.4) * (0.45 + 1.3 * cloud) + vec3(0.75, 0.90, 1.25) * flash * roof;
	// Un filo di grana: senza, i toni così scuri fanno gli scalini.
	ALBEDO = color * dim + (grain(FRAGCOORD.xy + fract(clock) * 61.0) - 0.5) * 0.0045;
}
