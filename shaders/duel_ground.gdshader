// Il terreno della radura del duello: erba, terra battuta nel campo, e il
// terreno corrotto con le vene viola che pulsano sotto il boss. Disegnato a
// quadretti, come gli sprite.
shader_type spatial;
render_mode unshaded;

#include "res://shaders/duel_noise.gdshaderinc"
#include "res://shaders/duel_light.gdshaderinc"
#include "res://shaders/duel_gust.gdshaderinc"

const float PIXELS_PER_UNIT = 20.0;

uniform float clock = 0.0;
uniform vec2 boss;
uniform vec2 tamer;
// Fin dove arriva la corruzione attorno al boss.
uniform float corruption_reach = 3.4;
// Quanto si vede: 0 = la radura senza il boss (il bivacco della pagina Squadra).
uniform float corruption = 1.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (floor(world.xz * PIXELS_PER_UNIT) + 0.5) / PIXELS_PER_UNIT;
	vec2 middle = (boss + tamer) * 0.5;
	float wide = blotches(p * 0.8);
	float fine = blotch(p * 14.0);
	// Erba attorno, terra battuta nel campo.
	vec3 grass = mix(vec3(0.085, 0.085, 0.19), vec3(0.15, 0.155, 0.31), floor((wide * 0.7 + blotch(p * 5.0) * 0.3) * 6.0) / 6.0);
	grass += vec3(0.03, 0.035, 0.07) * step(0.78, fine);
	vec3 earth = mix(vec3(0.20, 0.165, 0.33), vec3(0.31, 0.26, 0.46), floor((blotches(p * 1.7 + 3.0) * 0.75 + fine * 0.25) * 5.0) / 5.0);
	float edge = length((p - middle) * vec2(0.86, 1.15)) + (wide - 0.5) * 2.4;
	vec3 color = mix(grass, earth, smoothstep(8.6, 7.4, edge) * 0.85);
	color *= 0.72 + 0.5 * smoothstep(9.0, 0.0, length(p - middle));
	// La corruzione attorno al boss.
	vec2 away = p - boss;
	float far = length(away);
	float angle = atan(away.y, away.x);
	float reach = corruption_reach + blotches(vec2(angle * 2.0, 1.0)) * corruption_reach * 0.65;
	float inside = smoothstep(reach, reach - 1.4, far);
	color = mix(color, vec3(0.13, 0.03, 0.24) * (0.6 + wide), inside * 0.88 * corruption);
	float vein = abs(sin(angle * 5.0 + blotch(p * 1.3) * 3.5 + sin(far * 1.6) * 0.7));
	float lit = smoothstep(0.10 + 0.02 * far, 0.0, vein) * smoothstep(reach + 1.8, reach - 1.2, far);
	lit = max(lit, smoothstep(0.035, 0.0, abs(blotch(p * 1.9) - 0.5)) * inside * 0.8);
	color += vec3(0.72, 0.16, 1.0) * lit * (0.55 + 0.45 * sin(far * 1.8 - TIME * 3.0)) * 1.6 * corruption;
	color += vec3(0.32, 0.07, 0.55) * exp(-far * 0.36) * corruption;
	// La voce del boss raschia la terra: polvere e brace strisciano nel suo verso.
	vec2 gust = gusted(p, clock);
	float blown = length(gust);
	if (blown > 0.01) {
		vec2 way = gust / blown;
		float along = dot(p, way);
		float across = dot(p, vec2(-way.y, way.x));
		float dust = blotch(vec2(along * 1.6 - clock * 22.0, across * 9.0));
		color += vec3(0.42, 0.27, 0.46) * blown * smoothstep(0.42, 0.75, dust) + vec3(1.0, 0.20, 0.08) * blown * smoothstep(0.80, 0.90, dust);
	}
	color += light_at(p) * (0.35 + wide * 0.6);
	// Lontano sfuma nella nebbia.
	color = mix(color, vec3(0.13, 0.08, 0.25), smoothstep(10.0, 26.0, length(world.xz - middle)));
	ALBEDO = pow(max(color, vec3(0.0)), vec3(1.3));
}
