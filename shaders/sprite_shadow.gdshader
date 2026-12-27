shader_type spatial;
// L'ombra a terra di una figura sola (i mostri della squadra, il domatore):
// un riquadro grande come la figura e messo dove sta lei, che qui viene steso
// sul terreno a forma di ombra.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/shadow_cast.gdshaderinc"

// La figura di cui fare la sagoma; senza, l'ombra è un ovale.
uniform sampler2D sprite : filter_linear_mipmap;
uniform bool use_sprite = false;
uniform bool flip = false;
// La quota del terreno sotto i piedi della figura.
uniform float feet_height = 0.0;
// Tante figure insieme (le creature evocate): ognuna chiede la sua quota.
uniform bool feet_on_ground = false;
// Quanto è sparita la figura (0-1): l'ombra va via con lei.
uniform float gone = 0.0;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float feet = feet_on_ground ? ground_at(MODEL_MATRIX[3].xz) : feet_height;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(planted_point(world, feet, CAMERA_POSITION_WORLD), 1.0)).xyz;
}

void fragment() {
	if (use_sprite) {
		if (texture(sprite, vec2(flip ? 1.0 - UV.x : UV.x, UV.y)).a < 0.5) {
			discard;
		}
	} else if (length(UV * 2.0 - 1.0) > 1.0) {
		discard;
	}
	ALBEDO = shadow_color.rgb;
	ALPHA = shadow_color.a * (1.0 - gone);
}
