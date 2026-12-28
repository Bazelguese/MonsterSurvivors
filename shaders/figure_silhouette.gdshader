shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, depth_test_inverted;
// La sagoma di domatore e mostri coperti dalla mappa, nella partita (passo K3b; la mette
// FigureSilhouette). È la stessa figura di un colore solo, disegnata una seconda volta nei
// pixel dove valgono tutte e tre:
// - ciò che è già disegnato lì le sta davanti (depth_test_inverted) di più di `margin`;
// - ciò che è già disegnato lì è la mappa, terreno o roccia: lo dice la profondità. Non sta
//   sopra il tetto (is_map) e non è un riquadro rivolto alla camera (faces_eye), com'è ogni
//   sprite del gioco. Così non finisce sopra uno sprite opaco, di qualunque shader, che stia
//   davanti alla roccia. Restano due errori possibili: su una figura che non è uno sprite
//   (la capsula) i pixel sotto il tetto della tabella contano come mappa, cioè una striscia
//   ai piedi e ciò che sta a meno di una cella da una pietra; e una faccia di pietra rivolta
//   proprio alla camera conta come sprite, e lì la sagoma manca;
// - fra la figura e l'occhio il tetto supera la linea (map_covers).
// Un pezzo di figura sotto il terreno è sepolto, non coperto: niente sagoma (is_buried). È la
// metà di sotto di un mostro a terra, steso attorno ai suoi piedi.
// Ciò che è trasparente non scrive la profondità: resta sopra per l'ordine di disegno
// (FigureSilhouette.ALLY_PRIORITY). Una pianta o un osso davanti non sono mappa: lì niente
// sagoma.
// Lo stencil lo usano solo le sagome: due una sull'altra non si sommano.
// Di spalle non si disegna (cull_back): il retro della capsula sta dietro il suo davanti.
stencil_mode read, write, compare_not_equal, 1;

#include "res://shaders/map_cover.gdshaderinc"

// Senza disegno (la capsula del domatore) la figura è tutta la sua forma.
uniform sampler2D sprite : filter_linear_mipmap, repeat_disable, hint_default_white;
// Ciò che è già disegnato, prima delle cose trasparenti.
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
// Il colore, e quanto copre ciò che ha sotto (alfa).
uniform vec4 flat_color : source_color = vec4(1.0);
// Di quanto ciò che copre deve stare più vicino alla camera della figura (unità): sotto,
// niente sagoma. È il piede che affonda in un pendio.
uniform float margin = 0.0;
// Falso = spenta (per le prove).
uniform bool shown = true;

// Quanti gradini ha la profondità (24 bit).
const float DEPTH_STEPS = 16777216.0;

// Il punto della figura nel mondo: già avvicinato, e dov'è davvero.
varying vec3 spot;
varying vec3 own_spot;
// Quanto è lontano dall'occhio il punto avvicinato, in quota di quello vero.
varying flat float nearer;

// Quanti pixel lontano si guarda per sapere se una superficie è rivolta alla camera. Due
// volte: a cavallo dello spigolo fra due facce di pietra la distanza a tre pixel può tornare
// uguale per caso, e la sagoma si bucava in una fila di puntini.
const float FACING_STEP = 3.0;
const float FACING_STEP_NEAR = 2.0;

vec3 drawn(vec2 uv, mat4 inv_projection, mat4 inv_view) {
	return drawn_at(textureLod(depth_map, uv, 0.0).r, uv, inv_projection, inv_view);
}

// Le distanze lungo lo sguardo di ciò che è disegnato a `pixels` da un pixel: a sinistra e a
// destra (xy), sotto e sopra (zw).
vec4 around(float pixels, vec2 uv, vec2 screen, mat4 inv_projection) {
	vec2 side = vec2(pixels / screen.x, 0.0);
	vec2 up = vec2(0.0, pixels / screen.y);
	mat4 stay = mat4(1.0);
	return -vec4(drawn(uv - side, inv_projection, stay).z, drawn(uv + side, inv_projection, stay).z,
			drawn(uv - up, inv_projection, stay).z, drawn(uv + up, inv_projection, stay).z);
}

void vertex() {
	// Dove sta sullo schermo lo calcola Godot, come per la figura: VERTEX non si tocca, e qui
	// non si usano né skip_vertex_transform né MODELVIEW_MATRIX. Basta uno dei due perché la
	// scheda faccia lo stesso conto in un altro ordine: il disegno si legge un filo più in là, e
	// sull'orlo un pixel che la figura taglia (alfa 0,498) diventava sagoma (0,501).
	// Il punto avvicinato all'occhio di `margin` serve solo a sapere chi le sta davanti. Si
	// avvicina lungo la linea verso l'occhio: la tabella del tetto e la profondità partono così
	// dallo stesso punto.
	float away = -(VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).z;
	nearer = 1.0 - margin / max(away, margin * 2.0);
	own_spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	spot = mix(CAMERA_POSITION_WORLD, own_spot, nearer);
}

void fragment() {
	// Lo stesso taglio della figura.
	if (!shown || texture(sprite, UV).a < 0.5) {
		discard;
	}
	float depth = textureLod(depth_map, SCREEN_UV, 0.0).r;
	// Le distanze lungo lo sguardo, qui e nei pixel attorno: i più vicini solo se servono.
	float here = -drawn_at(depth, SCREEN_UV, INV_PROJECTION_MATRIX, mat4(1.0)).z;
	// Ciò che è disegnato le sta davanti, ma di meno del margine.
	if (here >= -VERTEX.z * nearer) {
		discard;
	}
	if (is_buried(own_spot) || !is_map(drawn_at(depth, SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX))) {
		discard;
	}
	// Quanto distano due pixel vicini nel mondo, e il passo più piccolo che la profondità sa
	// scrivere lì.
	float reach = here * 2.0 / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));
	float grain = here * here * 2.0 / (abs(PROJECTION_MATRIX[3][2]) * DEPTH_STEPS);
	vec4 far = around(FACING_STEP, SCREEN_UV, VIEWPORT_SIZE, INV_PROJECTION_MATRIX);
	if ((faces_eye(here, far, reach * FACING_STEP, grain)
			&& faces_eye(here, around(FACING_STEP_NEAR, SCREEN_UV, VIEWPORT_SIZE, INV_PROJECTION_MATRIX), reach * FACING_STEP_NEAR, grain))
			|| is_tip(here, around(1.0, SCREEN_UV, VIEWPORT_SIZE, INV_PROJECTION_MATRIX), far, reach, grain)) {
		discard;
	}
	// Per ultima la domanda che costa di più: la camminata sulla tabella del tetto.
	if (!map_covers(spot, CAMERA_POSITION_WORLD)) {
		discard;
	}
	ALBEDO = flat_color.rgb;
	ALPHA = flat_color.a;
}
