shader_type spatial;
// Il cortile: tessuto dipinto e luce cotta dal forno (yard_model.py). Alfa: 0 = vuoto (la rete), metà = brilla da solo.
render_mode cull_back, specular_disabled;
uniform sampler2D cloth : source_color, filter_nearest_mipmap_anisotropic;
uniform sampler2D lume : filter_nearest_mipmap;
uniform float strength = 1.55;
uniform bool holes = false;
void fragment() {
	vec4 c = texture(cloth, UV);
	if (holes) c = textureLod(cloth, UV, 0.0);
	if (c.a < 0.25) discard;
	c.rgb = mix(vec3(dot(c.rgb, vec3(0.3, 0.55, 0.15))), c.rgb, 0.86);
	float own = 1.0 - step(0.75, c.a);
	ALBEDO = c.rgb * (1.0 - own);
	EMISSION = c.rgb * mix(texture(lume, UV).rgb * 3.0 * strength, vec3(1.0), own);
	ROUGHNESS = 1.0;
}
