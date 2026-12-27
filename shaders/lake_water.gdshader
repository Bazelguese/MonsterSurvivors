shader_type spatial;
render_mode unshaded, shadows_disabled;
// L'acqua del lago delle domande: rimanda l'immagine di una seconda camera capovolta sotto il pelo
// dell'acqua (LakeStage), increspata dal vento, coi cerchi che partono dai piedi di chi ci sta sopra.

#include "res://shaders/duel_noise.gdshaderinc"

uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform float clock = 0.0;
// Quanto è mossa: 0 = uno specchio.
uniform float rough = 1.0;
uniform vec3 deep = vec3(0.006, 0.011, 0.018);
// I cerchi: x, z, da quanti secondi si allargano, quanto sono forti (0 = niente).
uniform vec4 rings[12];
// Quanto è uno specchio pulito anche guardato dall'alto (il riflesso dell'ultima domanda).
uniform float clear = 0.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 spot = world.xz;
	float far = length(world - CAMERA_POSITION_WORLD);
	vec2 waves = vec2(blotches(spot * vec2(1.1, 3.2) + clock * vec2(0.10, 0.22)), blotches(spot * vec2(1.6, 5.0) - clock * vec2(0.07, 0.31) + 9.0)) - 0.5;
	vec2 push = waves * vec2(0.012, 0.05) * rough * (0.35 + 0.65 * smoothstep(1.0, 14.0, far));
	float glint = 0.0;
	for (int k = 0; k < 12; k++) {
		if (rings[k].w <= 0.0) {
			continue;
		}
		vec2 out_of = spot - rings[k].xy;
		float edge = length(out_of) - rings[k].z * 0.75;
		float wave = sin(edge * 17.0) * exp(-edge * edge * 5.0) * exp(-rings[k].z * 0.55) * rings[k].w;
		push += normalize(out_of + vec2(0.0001)) * wave * vec2(0.018, 0.03);
		glint += max(wave, 0.0) * 0.07;
	}
	vec3 color = texture(mirror, vec2(SCREEN_UV.x + push.x, 1.0 - SCREEN_UV.y - push.y)).rgb;
	float steep = clamp(normalize(CAMERA_POSITION_WORLD - world).y, 0.0, 1.0);
	color = mix(deep, color, mix(mix(0.50, 0.93, pow(1.0 - steep, 3.0)), 0.98, clear));
	ALBEDO = color + vec3(0.5, 0.56, 0.6) * glint + (grain(FRAGCOORD.xy + fract(clock) * 37.0) - 0.5) * 0.0045;
}
