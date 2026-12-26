shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
// La luce ai piedi del domatore: lui è scuro, e questa lo fa trovare a colpo d'occhio. A quadretti
// e col retino, come i disegni del gioco. Numeri: data/config/tamer_model.tres.

#include "res://shaders/terrain.gdshaderinc"

uniform vec4 light_color : source_color = vec4(1.0);
// 0 = un disco dal bordo netto, 1 = sfuma dal centro in fuori come una lanterna.
uniform float softness = 1.0;
// Il lato di un quadretto, in parti del raggio.
uniform float grain = 0.05;
uniform float ground_height = 0.02;
uniform float raised = 0.0;

const int BAYER[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
// In quanti gradini cala la luce.
const float STEPS = 5.0;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world.y = (terrain_size > 0.0 ? ground_at(world.xz) : MODEL_MATRIX[3].y - raised) + ground_height;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(world, 1.0));
}

void fragment() {
	vec2 cell = floor((UV * 2.0 - 1.0) / grain);
	float far = length((cell + 0.5) * grain);
	if (far > 1.0) {
		discard;
	}
	float strength = mix(1.0, pow(1.0 - far, 1.4), softness);
	ivec2 dot_at = ivec2(mod(cell, 4.0));
	float dither = (float(BAYER[dot_at.y * 4 + dot_at.x]) + 0.5) / 16.0;
	ALBEDO = light_color.rgb;
	ALPHA = light_color.a * floor(strength * STEPS + dither) / STEPS;
}
