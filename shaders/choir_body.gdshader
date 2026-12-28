shader_type spatial;
render_mode unshaded, cull_disabled;
// La stoffa del Coro: si vede da tutte e due le parti, perché gli stracci sono un telo solo.

#include "res://shaders/choir_light.gdshaderinc"

uniform sampler2D cloth : source_color, filter_nearest_mipmap;

void fragment() {
	vec3 n = normalize(NORMAL);
	ALBEDO = choir_lit(texture(cloth, UV).rgb, n, normalize(VIEW), VIEW_MATRIX);
}
