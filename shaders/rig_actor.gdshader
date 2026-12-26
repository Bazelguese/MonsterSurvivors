// Un mostro a ossa nella scena del duello. Come duel_actor (notte, luna, lampi),
// ma i pezzi stanno in un atlante: la luce si legge dal disegno intero (UV2).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha, shadows_disabled;

#include "res://shaders/duel_light.gdshaderinc"

uniform sampler2D sprite : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform bool flip = false;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 flash_color = vec3(1.0);
uniform float flash = 0.0;
uniform vec3 night : source_color = vec3(0.62, 0.60, 0.92);
uniform vec3 rim_color : source_color = vec3(0.72, 0.45, 1.0);
uniform vec2 rim_from = vec2(1.0, -0.35);

// Quanto è sparita (0-1): si sgrana a puntini, come duel_actor.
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
	vec4 texel = texture(sprite, UV);
	vec2 toward = rim_from * vec2(flip ? -1.0 : 1.0, 1.0) * RIM_WIDTH;
	float whole = texture(picture, UV2).a;
	float rim = clamp(whole - texture(picture, UV2 + toward).a, 0.0, 1.0) * 0.9 + clamp(whole - texture(picture, UV2 + toward * 2.2).a, 0.0, 1.0) * 0.45;
	vec3 color = texel.rgb * mix(night * 0.82, vec3(1.0, 0.98, 1.02), smoothstep(-0.1, 0.75, 1.0 - UV2.y));
	color += texel.rgb * glow * 1.2 + glow * rim * 0.9 + rim_color * rim;
	ALBEDO = mix(color * tint.rgb, flash_color, clamp(flash, 0.0, 1.0));
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
