shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
// L'ombra del Coro, stoffa e maschere insieme: schiacciata a terra dalla parte delle altre ombre. Lo
// stencil la dipinge una volta sola, anche dove le maschere si coprono.
stencil_mode read, write, compare_not_equal, 9;

#include "res://shaders/terrain.gdshaderinc"
#include "res://shaders/choir_arm.gdshaderinc"

uniform vec2 shadow_reach = vec2(0.4, 0.7);
uniform vec4 shadow_color : source_color = vec4(0.0, 0.0, 0.0, 0.5);
uniform float ground_height = 0.03;
// Quanto è sparito chi la fa (0-1).
uniform float gone = 0.0;

uniform mat4 rooted = mat4(1.0);
uniform bool is_rooted = false;

void vertex() {
	if (is_rooted) {
		VERTEX = mix(VERTEX, (rooted * vec4(VERTEX, 1.0)).xyz, UV2.x);
	}
	if (UV2.x > 150.0) {
		choir_arm(VERTEX, NORMAL, UV2, INSTANCE_CUSTOM.yzw, mod(COLOR.a, 2.0), INSTANCE_CUSTOM.x, MODEL_MATRIX);
	}
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world.xz += shadow_reach * max(world.y - ground, 0.0);
	world.y = (terrain_size > 0.0 ? ground_at(world.xz) : ground) + ground_height;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(world, 1.0));
}

void fragment() {
	ALBEDO = shadow_color.rgb;
	ALPHA = shadow_color.a * (1.0 - gone);
}
