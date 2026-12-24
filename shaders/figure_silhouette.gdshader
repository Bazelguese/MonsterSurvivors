shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, depth_test_inverted, skip_vertex_transform;
// La sagoma di domatore e mostri coperti dalla mappa, nella partita (passo K3b; la mette
// FigureSilhouette). È la stessa figura di un colore solo, disegnata una seconda volta dove:
// - qualcosa di già disegnato le sta davanti (depth_test_inverted), e
// - fra lei e l'occhio c'è il terreno o una roccia (map_covers): un nemico, un evocato o
//   un'altra figura davanti non la fanno comparire, senza che i loro shader sappiano niente.
// Lo stencil lo usano solo le sagome: due una sull'altra non si sommano.
// Di spalle non si disegna (cull_back): il retro della capsula sta dietro il suo davanti.
stencil_mode read, write, compare_not_equal, 1;

#include "res://shaders/map_cover.gdshaderinc"

// Senza disegno (la capsula del domatore) la figura è tutta la sua forma.
uniform sampler2D sprite : filter_linear_mipmap, repeat_disable, hint_default_white;
// Il colore, e quanto copre ciò che ha sotto (alfa).
uniform vec4 flat_color : source_color = vec4(1.0);
// Di quanto ciò che copre deve stare più vicino alla camera della figura (unità): sotto,
// niente sagoma. È il piede che affonda in un pendio.
uniform float margin = 0.0;
// Falso = spenta (per le prove).
uniform bool shown = true;

// Il punto della figura nel mondo, già avvicinato.
varying vec3 spot;

void vertex() {
	// Come shaders/map_silhouette.gdshader: tutta la figura si avvicina alla camera, e sullo
	// schermo resta identica. Si avvicina lungo la linea verso l'occhio: la tabella del tetto
	// e la profondità partono così dallo stesso punto.
	vec3 origin = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float nearer = 1.0 - margin / max(-origin.z, margin * 2.0);
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * nearer;
	spot = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Lo stesso taglio della figura.
	if (!shown || texture(sprite, UV).a < 0.5 || !map_covers(spot, CAMERA_POSITION_WORLD)) {
		discard;
	}
	ALBEDO = flat_color.rgb;
	ALPHA = flat_color.a;
}
