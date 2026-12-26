// Un banco di nebbia bassa che scorre piano.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

#include "res://shaders/duel_noise.gdshaderinc"

// L'orologio della radura (DuelScenery): rallenta con la scena.
uniform float clock = 0.0;
uniform vec3 color : source_color = vec3(0.35, 0.22, 0.6);
uniform float amount = 0.5;
uniform float bank_seed = 0.0;

void fragment() {
	vec2 p = vec2(UV.x * 7.0 + clock * 0.10 + bank_seed, UV.y * 2.0);
	float mist = blotch(p) * 0.5 + blotch(p * 2.2 + vec2(clock * 0.13, 0.0)) * 0.32 + blotch(p * 4.7) * 0.18;
	float edges = smoothstep(0.0, 0.75, UV.y) * smoothstep(1.0, 0.82, UV.y) * smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	ALBEDO = color;
	ALPHA = smoothstep(0.32, 0.85, mist) * edges * amount;
}
