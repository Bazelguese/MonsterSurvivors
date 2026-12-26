shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, depth_test_inverted, skip_vertex_transform;
// La sagoma di una figura di prova coperta da terreno, rocce o oggetti della mappa
// (scripts/ui/map_view_figures.gd): la stessa forma, di un colore solo, disegnata una
// seconda volta ma solo dove qualcosa le sta davanti (depth_test_inverted: passa dove
// c'è già qualcosa di più vicino). Le altre figure non contano: dove una figura si vede
// ha lasciato il suo segno (lo stencil a 1, shaders/map_figure.gdshader) e lì la sagoma
// non si disegna. Lo stesso segno lo lascia la sagoma: due una sull'altra non si sommano.
stencil_mode read, write, compare_not_equal, 1;

uniform sampler2D sprite : filter_linear_mipmap, repeat_disable, hint_default_white;
// Il colore, e quanto copre ciò che ha sotto (alfa).
uniform vec4 flat_color : source_color = vec4(1.0);
// Di quanto ciò che copre deve stare più vicino alla camera della figura (unità): sotto,
// niente sagoma. È il piede che affonda in un pendio, o un ciuffo proprio davanti.
uniform float margin = 0.0;

void vertex() {
	// Tutta la figura si avvicina alla camera della stessa quota: sullo schermo resta
	// identica, punto per punto, e cambia solo quanto è lontana. La quota si conta dove
	// sta la figura (la sua origine); vicinissimo alla camera non passa mai la metà.
	vec3 origin = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float nearer = 1.0 - margin / max(-origin.z, margin * 2.0);
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * nearer;
}

void fragment() {
	// Lo stesso taglio della figura.
	if (texture(sprite, UV).a < 0.5) {
		discard;
	}
	ALBEDO = flat_color.rgb;
	ALPHA = flat_color.a;
}
