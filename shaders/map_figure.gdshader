shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Una figura di prova della vetrina della mappa (scripts/ui/map_view_figures.gd): il suo
// disegno coi suoi colori (i mostri), o di un colore solo (le sagome dell'orda, il
// domatore, e la maschera con cui i controlli trovano i pixel delle creature).
// Dove si vede lascia un segno (lo stencil a 1): lì nessuna sagoma di figura coperta si
// disegna, così una figura davanti a un'altra non la fa comparire
// (shaders/map_silhouette.gdshader).
stencil_mode write, compare_always, 1;

// Senza disegno (la capsula del domatore) la figura è tutta la sua forma.
uniform sampler2D sprite : source_color, filter_linear_mipmap, repeat_disable, hint_default_white;
uniform vec4 flat_color : source_color = vec4(1.0);
// Quanto del colore solo: 1 = solo quello, 0 = il disegno com'è.
uniform float flat_share : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	// Lo stesso taglio di Sprite3D con alpha_cut = 1.
	vec4 drawn = texture(sprite, UV);
	if (drawn.a < 0.5) {
		discard;
	}
	ALBEDO = mix(drawn.rgb, flat_color.rgb, flat_share);
}
