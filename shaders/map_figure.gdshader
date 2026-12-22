shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Una figura di prova della vetrina della mappa, di un colore solo: la sagoma del
// disegno e basta (scripts/ui/map_view_figures.gd). Le sagome dell'orda, e la maschera
// con cui i controlli trovano i pixel delle creature.

uniform sampler2D sprite : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 flat_color : source_color = vec4(1.0);

void fragment() {
	// Lo stesso taglio di Sprite3D con alpha_cut = 1.
	if (texture(sprite, UV).a < 0.5) {
		discard;
	}
	ALBEDO = flat_color.rgb;
}
