// I segni dell'ottavo gruppo (BoutView). INSTANCE_CUSTOM.x = quale disegno; y = 1 se è in grigio e
// prende il colore dell'istanza: lo scuro ne diventa l'ombra, il chiaro la luce.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D sheet : filter_nearest, repeat_disable;
uniform float kinds = 4.0;
varying flat float tinted;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

void vertex() {
	UV.x = (UV.x + INSTANCE_CUSTOM.x) / kinds;
	tinted = INSTANCE_CUSTOM.y;
}

void fragment() {
	vec4 texel = texture(sheet, UV);
	float light = texel.r;
	vec3 dyed = light < 0.5 ? COLOR.rgb * light * 2.0 : mix(COLOR.rgb, vec3(1.0), light * 2.0 - 1.0);
	vec3 seen = tinted > 0.5 ? dyed : texel.rgb * COLOR.rgb;
	ALBEDO = OUTPUT_IS_SRGB ? seen : to_linear(seen);
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
