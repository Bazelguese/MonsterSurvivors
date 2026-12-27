shader_type spatial;
render_mode unshaded, cull_back;
// Il domatore sul lago delle domande: il tessuto di sempre, quasi tutto in ombra, con la luna che gli
// accende i bordi. Finché non ha scelto la sciarpa non la porta: bare la toglie, e dov'è lo dice il
// confronto col foglio di un'altra sciarpa (other_cloth). Numeri: LakeConfig.

uniform sampler2D cloth : source_color, filter_nearest_mipmap;
uniform sampler2D other_cloth : source_color, filter_nearest;
uniform float bare = 0.0;
uniform vec3 light_from = vec3(-0.6, 0.8, 0.25);
uniform vec3 tone_dark : source_color = vec3(0.24, 0.29, 0.38);
uniform vec3 tone_middle : source_color = vec3(0.42, 0.48, 0.58);
uniform vec3 tone_light : source_color = vec3(0.72, 0.78, 0.86);
uniform float step_low = 0.42;
uniform float step_high = 0.72;
uniform float step_soft = 0.16;
uniform vec3 moon_direction = vec3(-0.09, 0.4, -1.0);
uniform vec3 rim_color : source_color = vec3(0.66, 0.74, 0.80);
uniform float rim_strength = 2.0;
uniform float rim_from = 0.2;
uniform float dim = 1.0;

void fragment() {
	vec4 paint = texture(cloth, UV);
	if (bare > 0.5 && distance(textureLod(cloth, UV, 0.0).rgb, texture(other_cloth, UV).rgb) > 0.02) {
		discard;
	}
	vec3 n = normalize(NORMAL);
	float lit = dot(n, normalize(light_from)) * 0.5 + 0.5;
	vec3 tone = mix(tone_dark, tone_middle, smoothstep(step_low - step_soft, step_low + step_soft, lit));
	tone = mix(tone, tone_light, smoothstep(step_high - step_soft, step_high + step_soft, lit));
	// Il tessuto dice anche cosa brilla da solo: gli occhi nel cappuccio (alfa a metà).
	float glows = 1.0 - step(0.75, paint.a);
	vec3 flat_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float edge = min(1.0 - min(abs(dot(n, normalize(VIEW))), 1.0), 1.3 - abs(dot(flat_n, normalize(VIEW))));
	float moonlit = clamp(dot(n, normalize((VIEW_MATRIX * vec4(moon_direction, 0.0)).xyz)) * 1.4, 0.0, 1.0);
	vec3 color = paint.rgb * tone + rim_color * rim_strength * moonlit * smoothstep(rim_from, 1.0, edge) * (0.3 + paint.rgb * 1.4);
	ALBEDO = mix(color * dim, paint.rgb, glows);
}
