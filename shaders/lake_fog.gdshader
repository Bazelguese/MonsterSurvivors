shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Un banco di foschia sul lago delle domande: si muove piano di lato e sfuma ai bordi.

#include "res://shaders/duel_noise.gdshaderinc"

uniform float clock = 0.0;
uniform float seed = 0.0;
uniform float thick = 0.4;
uniform vec3 tone = vec3(0.24, 0.29, 0.34);
uniform float dim = 1.0;

void fragment() {
	float mist = smoothstep(0.30, 0.8, blotches(vec2(UV.x * 7.0 + clock * 0.05 + seed * 5.0, UV.y * 1.6 + seed)));
	mist *= smoothstep(1.0, 0.72, UV.y) * smoothstep(0.0, 0.75, UV.y) * smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x);
	ALBEDO = tone * dim;
	ALPHA = mist * thick;
}
