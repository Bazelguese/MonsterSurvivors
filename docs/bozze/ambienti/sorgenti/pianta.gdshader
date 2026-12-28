shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert, shadows_disabled;
// Bozza: le piante della brughiera (art/moor/plants.png) coi colori di un altro ambiente. UV2 = quale disegno, tinta.
uniform sampler2D sheet : filter_linear_mipmap; uniform vec3 leaf_low : source_color; uniform vec3 leaf_high : source_color; uniform vec3 bud : source_color;
uniform vec3 ink : source_color = vec3(0.05, 0.04, 0.07); uniform float own = 0.0;
void fragment() {
	vec4 s = texture(sheet, (vec2(mod(UV2.x, 4.0), floor(UV2.x / 4.0)) + UV) / vec2(4.0, 2.0));
	float t = 0.8 + 0.4 * UV2.y; vec3 c = mix(leaf_low, leaf_high, clamp((s.r - 0.4) / 0.6, 0.0, 1.0)) * t;
	c = mix(c, bud * (0.45 + 0.6 * s.r), step(0.5, s.g)); c = mix(ink, c, smoothstep(0.15, 0.32, s.r));
	ALBEDO = c; EMISSION = c * own; ALPHA = s.a; ALPHA_SCISSOR_THRESHOLD = 0.5; NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
