// L'ombra di un mostro a ossa. Come sprite_shadow, ma i pezzi si coprono fra loro:
// ogni punto del terreno si scurisce una volta sola (lo segna lo stencil).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
stencil_mode read, write, compare_not_equal, 3;

#include "res://shaders/shadow_cast.gdshaderinc"

uniform sampler2D sprite : filter_linear_mipmap;
uniform float feet_height = 0.0;
// Quanto è sparita la figura (0-1): l'ombra va via con lei.
uniform float gone = 0.0;
// Quello che sta sotto terra (la talpa mezza sepolta) non fa ombra.
varying float above;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	above = world.y - feet_height;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(planted_point(world, feet_height, CAMERA_POSITION_WORLD), 1.0)).xyz;
}

void fragment() {
	if (texture(sprite, UV).a < 0.5 || above < -0.12) {
		discard;
	}
	ALBEDO = shadow_color.rgb;
	ALPHA = shadow_color.a * (1.0 - gone);
}
