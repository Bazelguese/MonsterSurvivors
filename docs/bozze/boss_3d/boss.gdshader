shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D cloth : source_color, filter_nearest_mipmap;
uniform vec3 moon_direction = vec3(0.7, 0.2, -0.7);
void fragment() {
	vec3 n = normalize(NORMAL);
	float lit = dot(n, normalize(vec3(-0.6, 0.75, 0.45))) * 0.5 + 0.5;
	vec3 tone = mix(vec3(0.30, 0.27, 0.42), vec3(0.72, 0.66, 0.80), smoothstep(0.25, 0.60, lit));
	tone = mix(tone, vec3(1.22, 1.12, 1.08), smoothstep(0.55, 0.92, lit));
	vec4 paint = texture(cloth, UV);
	float glows = 1.0 - step(0.5, paint.a);
	vec3 color = paint.rgb * mix(tone, vec3(1.6, 1.0, 1.0), glows);
	vec3 moon = normalize((VIEW_MATRIX * vec4(moon_direction, 0.0)).xyz);
	float edge = smoothstep(0.35, 1.0, 1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0));
	color += vec3(0.62, 0.52, 1.0) * 2.0 * clamp(dot(n, moon) * 1.4, 0.0, 1.0) * edge * (0.06 + paint.rgb * 1.2) * (1.0 - glows);
	ALBEDO = color;
}
