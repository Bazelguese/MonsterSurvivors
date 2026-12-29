shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, depth_test_inverted;
// La sagoma di domatore e mostri coperti dalla mappa, nella partita (passo K3b; la mette
// FigureSilhouette). È la stessa figura di un colore solo, disegnata una seconda volta nei
// pixel dove valgono tutte e due:
// - ciò che è già disegnato lì le sta davanti di più di `margin` (depth_test_inverted);
// - ciò che è già disegnato lì è la mappa, terreno o roccia: lo dice il segno che lei lascia
//   (lo stencil a 2, shaders/map_terrain.gdshader). Chi sta davanti alla pietra, di qualunque
//   shader e forma, non ha quel segno, e non prende la sagoma.
// Un pezzo di figura sotto il terreno è sepolto, non coperto: niente sagoma (is_buried). È la
// metà di sotto di un mostro a terra, steso attorno ai suoi piedi.
// Ciò che è trasparente non scrive la profondità: resta sopra per l'ordine di disegno
// (FigureSilhouette.ALLY_PRIORITY). Una pianta o un osso davanti non lasciano il segno: lì
// niente sagoma.
// La sagoma mette il segno a 1: due una sull'altra non si sommano (passa solo chi trova più di 1).
// Di spalle non si disegna (cull_back): di una figura piena si vede solo il davanti.
stencil_mode read, write, compare_less, 1;

#include "res://shaders/map_cover.gdshaderinc"

// Senza disegno (il domatore) la figura è tutta la sua forma.
uniform sampler2D sprite : filter_linear_mipmap, repeat_disable, hint_default_white;
// Il colore, e quanto copre ciò che ha sotto (alfa).
uniform vec4 flat_color : source_color = vec4(1.0);
// Di quanto ciò che copre deve stare più vicino alla camera della figura (unità): sotto,
// niente sagoma. È il piede che affonda in un pendio.
uniform float margin = 0.0;
// Falso = spenta (per le prove).
uniform bool shown = true;

// Il punto della figura nel mondo, dov'è davvero.
varying vec3 own_spot;
// Quanto è lontano dall'occhio il punto avvicinato del margine, in quota di quello vero.
varying flat float nearer;

void vertex() {
	// Dove sta sullo schermo lo calcola Godot, come per la figura: VERTEX non si tocca, e qui
	// non si usano né skip_vertex_transform né MODELVIEW_MATRIX. Basta uno dei due perché la
	// scheda faccia lo stesso conto in un altro ordine: il disegno si legge un filo più in là, e
	// sull'orlo un pixel che la figura taglia (alfa 0,498) diventava sagoma (0,501).
	// Il margine sta nella sola distanza, in fragment (nearer_depth).
	float away = -(VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).z;
	nearer = 1.0 - margin / max(away, margin * 2.0);
	own_spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Lo stesso taglio della figura.
	if (!shown || texture(sprite, UV).a < 0.5 || is_buried(own_spot)) {
		discard;
	}
	DEPTH = nearer_depth(VERTEX, nearer, PROJECTION_MATRIX);
	ALBEDO = flat_color.rgb;
	ALPHA = flat_color.a;
}
