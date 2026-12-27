shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
#include "res://shaders/moor.gdshaderinc"
// Le ombre a terra di rocce e costruzioni: spariscono con chi sprofonda.
uniform vec4 shade : source_color = vec4(0.0, 0.0, 0.03, 0.42);
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	ALBEDO = shade.rgb;
	ALPHA = shade.a * (1.0 - clamp(sunken(at) * 0.5, 0.0, 1.0));
}
