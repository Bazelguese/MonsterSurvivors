shader_type spatial;
// La cabina: il tessuto dipinto dal forno, luci vere; ciò che ha l'alfa a metà brilla da solo.
render_mode cull_back, specular_disabled;
uniform sampler2D cloth : source_color, filter_nearest_mipmap_anisotropic;
uniform float shine = 1.0;
uniform float lift = 1.0;
void fragment() {
	vec4 c = texture(cloth, UV);
	float own = 1.0 - step(0.75, c.a);
	ALBEDO = c.rgb * lift * (1.0 - own);
	EMISSION = c.rgb * own * shine;
	ROUGHNESS = 1.0;
}
