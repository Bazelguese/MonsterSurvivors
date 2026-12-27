// Un mostro a ossa nella partita. Come lo sprite che sostituisce: niente luci, il colore del
// disegno per la tinta (luce degli effetti, mostro a terra), bordi netti.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D sprite : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	vec4 texel = texture(sprite, UV);
	ALBEDO = texel.rgb * tint.rgb;
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
