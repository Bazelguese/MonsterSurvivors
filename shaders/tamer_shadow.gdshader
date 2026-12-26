shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
// L'ombra del domatore in 3D: la figura schiacciata a terra dalla stessa parte delle ombre dei
// mostri (data/config/sprite_shade.tres). Lo stencil la dipinge una volta sola, se no dove il
// cappotto copre le gambe sarebbe più scura.
stencil_mode read, write, compare_not_equal, 7;

#include "res://shaders/terrain.gdshaderinc"

uniform vec2 shadow_reach = vec2(0.4, 0.7);
uniform vec4 shadow_color : source_color = vec4(0.0, 0.0, 0.0, 0.5);
uniform float ground_height = 0.02;
// Quanto sta più in alto del terreno (in sella).
uniform float raised = 0.0;
// Quanto è sparito (0-1): l'ombra va via con lui.
uniform float gone = 0.0;

void vertex() {
	float ground = MODEL_MATRIX[3].y - raised;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float height = max(world.y - ground, 0.0);
	world.xz += shadow_reach * height;
	// Sulle colline ogni punto si posa sul suo terreno.
	world.y = (terrain_size > 0.0 ? ground_at(world.xz) : ground) + ground_height;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(world, 1.0));
}

void fragment() {
	ALBEDO = shadow_color.rgb;
	ALPHA = shadow_color.a * (1.0 - gone);
}
