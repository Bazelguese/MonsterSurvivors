shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// L'eco di una maschera del Coro (ChoirVoices): la sua stessa faccia, a bocca aperta, fatta a retino, con la
// pelle ai bordi che resta indietro. COLOR = colore e quanto è fitta; INSTANCE_CUSTOM.x = quanto resta
// indietro, y = quanto è aperta la bocca.

uniform sampler2D cloth : source_color, filter_nearest_mipmap;

varying flat vec4 tint;
varying vec3 seen;

void vertex() {
	tint = COLOR;
	if (UV2.x < 50.0) {
		VERTEX.xy += UV2 * INSTANCE_CUSTOM.y;
	}
	float rim = smoothstep(0.12, 0.5, length(VERTEX.xy * vec2(1.25, 1.0)));
	VERTEX.z -= rim * rim * INSTANCE_CUSTOM.x;
	seen = VERTEX;
}

void fragment() {
	vec4 paint = texture(cloth, UV);
	float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy * 0.5), vec2(0.06711056, 0.00583715))));
	// Più è indietro la pelle, più è rada.
	float dense = tint.a * (1.0 - 0.75 * smoothstep(0.1, 1.5, -seen.z));
	if (paint.a < 0.2 || grain >= dense) {
		discard;
	}
	float eye = (1.0 - step(0.75, paint.a)) * step(paint.g * 3.0, paint.r);
	float light = dot(paint.rgb, vec3(0.34));
	float edge = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 bone = tint.rgb * (pow(light, 1.3) * 2.2 + 0.03 + 0.35 * edge * edge * step(0.02, light));
	ALBEDO = mix(bone, vec3(1.0, 0.08, 0.05), eye);
}
