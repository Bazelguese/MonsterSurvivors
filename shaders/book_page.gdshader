shader_type spatial;
render_mode cull_disabled, specular_disabled;
// La pagina dipinta del libro della mappa.
uniform sampler2D page : source_color, filter_linear_mipmap_anisotropic;

void fragment() {
	ALBEDO = texture(page, UV).rgb;
	ROUGHNESS = 1.0;
}
