// Una figura della scena del duello (mostri e domatore): lo sprite di notte,
// con un filo di luce dalla parte della luna, che si accende con gli effetti
// vicini. Uno sprite piatto rivolto alla camera, senza ombreggiatura vera.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha, shadows_disabled;

#include "res://shaders/duel_light.gdshaderinc"

uniform sampler2D sprite : source_color, filter_linear_mipmap, repeat_disable;
uniform bool flip = false;
// Tinta della figura (grigia se è KO).
uniform vec4 tint : source_color = vec4(1.0);
// Lampo quando è colpita: il colore e quanto copre.
uniform vec3 flash_color = vec3(1.0);
uniform float flash = 0.0;
uniform vec3 night : source_color = vec3(0.62, 0.60, 0.92);
uniform vec3 rim_color : source_color = vec3(0.72, 0.45, 1.0);
// Da che parte arriva la luna sullo schermo (x a destra, y in giù).
uniform vec2 rim_from = vec2(1.0, -0.35);

// Quanto è sparita (0-1): si sgrana a puntini, così resta senza trasparenze vere.
uniform float gone = 0.0;

const float RIM_WIDTH = 0.022;

varying flat vec3 glow;

void vertex() {
	glow = light_at(MODEL_MATRIX[3].xz);
}

void fragment() {
	if (gone > 0.0 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy * 0.5), vec2(0.06711056, 0.00583715)))) < gone) {
		discard;
	}
	vec2 uv = vec2(flip ? 1.0 - UV.x : UV.x, UV.y);
	vec4 texel = texture(sprite, uv);
	vec2 toward = rim_from * vec2(flip ? -1.0 : 1.0, 1.0) * RIM_WIDTH;
	float rim = clamp(texel.a - texture(sprite, uv + toward).a, 0.0, 1.0) * 0.9 + clamp(texel.a - texture(sprite, uv + toward * 2.2).a, 0.0, 1.0) * 0.45;
	vec3 color = texel.rgb * mix(night * 0.82, vec3(1.0, 0.98, 1.02), smoothstep(-0.1, 0.75, 1.0 - UV.y));
	color += texel.rgb * glow * 1.2 + glow * rim * 0.9 + rim_color * rim;
	ALBEDO = mix(color * tint.rgb, flash_color, clamp(flash, 0.0, 1.0));
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
