shader_type spatial;
// Una cosa piatta posata a terra (il cerchio sotto i mostri, quello del
// rialzo, che è un disegno): segue il pendio
// invece di tagliarlo. La sua quota di partenza è quella del suo centro.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

#include "res://shaders/terrain.gdshaderinc"

uniform vec4 color : source_color = vec4(1.0);
uniform sampler2D picture : source_color, hint_default_white, filter_linear, repeat_disable;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float rise = ground_at(world.xz) - ground_at(MODEL_MATRIX[3].xz);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world.x, world.y + rise, world.z, 1.0)).xyz;
}

void fragment() {
	vec4 drawn = texture(picture, UV) * color;
	ALBEDO = drawn.rgb;
	ALPHA = drawn.a;
}
