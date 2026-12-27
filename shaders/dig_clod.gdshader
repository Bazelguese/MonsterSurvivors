// Una zolla di terra sollevata (DigClods): foglio di sagome in grigio, colorato dall'istanza.
// INSTANCE_CUSTOM.x = quale sagoma.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform float kinds = 4.0;

void vertex() {
	UV.x = (UV.x + INSTANCE_CUSTOM.x) / kinds;
}

void fragment() {
	vec4 texel = texture(sheet, UV);
	ALBEDO = texel.rgb * COLOR.rgb;
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
