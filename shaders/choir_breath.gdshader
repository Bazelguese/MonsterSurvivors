shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// I fili dello sguardo e le lame d'aria del Coro (ChoirVoices). COLOR = colore e quanto sono fitti (retino).

varying flat vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy * 0.5), vec2(0.06711056, 0.00583715))));
	if (grain >= tint.a) {
		discard;
	}
	ALBEDO = tint.rgb;
}
