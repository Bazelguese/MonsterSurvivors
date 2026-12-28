// Un corpo nella scena dell'evoluzione: la luce lo riempie partendo dal cuore, finché resta solo la sagoma;
// poi, allo stesso modo, torna nei suoi colori. Si conta sul disegno intero (UV2), quindi segue le ossa.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D sprite : source_color, filter_linear_mipmap, repeat_disable;
// La cima della figura nel disegno (0 = in alto); i piedi stanno in fondo.
uniform float top = 0.0;
uniform vec3 cream : source_color;
uniform vec3 gold : source_color;
// Fin dove è arrivata la luce, dal cuore in fuori (0 = niente, 1 = tutto), e fin dove sono tornati i colori.
uniform float lit = 0.0;
uniform float back = 0.0;
// Quanto è sparito (0-1): a puntini.
uniform float gone = 0.0;

const float DOTS[16] = { 0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0 };

void fragment() {
	vec4 texel = texture(sprite, UV);
	ivec2 dot_ = ivec2(FRAGCOORD.xy) % 4;
	if (texel.a < 0.5 || (DOTS[dot_.y * 4 + dot_.x] + 0.5) / 16.0 < gone) {
		discard;
	}
	vec3 color = texel.rgb;
	vec2 heart = vec2(0.5, mix(top, 1.0, 0.55));
	float far = distance(UV2, heart) / 0.62;
	float high = (1.0 - UV2.y) / max(1.0 - top, 0.01);
	vec3 shine = mix(gold, cream, smoothstep(-0.5, 0.45, high));
	if (lit > 0.0) {
		float line = lit * 1.3 - 0.05 - far;
		color = mix(color, gold, 0.55 * smoothstep(-0.28, 0.0, line));
		color = mix(color, shine, smoothstep(0.0, 0.1, line));
	}
	if (back > 0.0) {
		float line = back * 1.45 - 0.05 - far;
		vec3 own = mix(texel.rgb, texel.rgb * 1.12 + gold * 0.16, 1.0 - back);
		color = mix(color, gold, smoothstep(-0.1, 0.0, line));
		color = mix(color, own, smoothstep(0.02, 0.16, line));
	}
	ALBEDO = color;
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
