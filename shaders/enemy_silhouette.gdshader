shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, depth_test_inverted;
// La sagoma viola, con gli occhi rossi, dei nemici coperti dalla mappa (docs/PIANO_CANYON.md,
// passo K4b). È un terzo disegno dello stesso MultiMesh dell'orda, dopo sprite e ombre: stessa
// posa e stessa alzata sul terreno di shaders/enemy_disc.gdshader. Dove appare lo decidono le
// stesse regole della sagoma degli alleati, shaders/figure_silhouette.gdshader: solo dove si vede
// la mappa (il segno 2), che le sta davanti di più di `margin`, e non dove il nemico è sepolto.
// Qui il segno è già 1 dove c'è la sagoma di un alleato, che quindi vince, o di un altro nemico.
// Icone, tessere degli stati, luce e tinta della mira non fanno sagoma: conta il solo disegno.
stencil_mode read, write, compare_less, 1;

#include "res://shaders/terrain.gdshaderinc"
#include "res://shaders/enemy_anim.gdshaderinc"
#include "res://shaders/map_cover.gdshaderinc"

uniform sampler2DArray sprites : filter_linear_mipmap;
// Dove sono gli occhi di ogni disegno (CorruptionConfig.eye_mask): da metà in su è l'occhio, sotto
// il suo bagliore, che sfuma.
uniform sampler2DArray eye_masks : hint_default_black, filter_linear_mipmap;
uniform vec3 eye_color : source_color = vec3(1.0, 0.1, 0.08);
// Il colore, e quanto copre ciò che ha sotto (alfa). Gli occhi coprono del tutto.
uniform vec4 flat_color : source_color = vec4(1.0);
uniform float margin = 0.0;

// Da quanto in su la maschera è occhio: un po' di bagliore compreso, se no sulla sagoma, che è
// piatta, l'occhio sembrerebbe più piccolo di quello del nemico in vista.
const float EYE_FROM = 0.3;

// Il punto del nemico nel mondo, dov'è davvero.
varying vec3 own_spot;
// Quanto è lontano dall'occhio il punto avvicinato del margine, in quota di quello vero.
varying flat float nearer;
// Lo strato del disegno (-1 = nessuno, un disco), se è specchiato e se ha gli occhi: li perde
// solo l'élite che si purifica col patto (quarto numero del dato extra negativo).
varying flat float layer;
varying flat float mirrored;
varying flat float has_eyes;

void vertex() {
	// Posa e alzata sono le stesse righe di shaders/enemy_disc.gdshader, e dove sta sullo schermo
	// lo calcola Godot come per lui (il perché è in shaders/figure_silhouette.gdshader).
	layer = -1.0;
	if (COLOR.a < 0.99) {
		layer = floor(COLOR.a * POSE_LAYERS_SCALE + 0.5) - 1.0;
		VERTEX = enemy_pose(VERTEX, COLOR, INSTANCE_CUSTOM, MODEL_MATRIX, INSTANCE_ID);
	}
	if (COLOR.g < 0.0) {
		// Un élite col suo corpo di ossa (HordeBones.SIGNS_ONLY): la sagoma la porta quello
		// (shaders/elite_silhouette.gdshader), qui ci sono solo i suoi segni.
		VERTEX = vec3(0.0);
	}
	mirrored = INSTANCE_CUSTOM.r;
	has_eyes = INSTANCE_CUSTOM.a < 0.0 ? 0.0 : 1.0;
	// Tutto il nemico sta alla quota del terreno sotto i suoi piedi.
	vec3 feet = (MODEL_MATRIX * vec4(0.0, -0.5, 0.0, 1.0)).xyz;
	if (terrain_size > 0.0) {
		float hill = ground_at(feet.xz);
		VERTEX += (inverse(MODEL_MATRIX) * vec4(0.0, hill, 0.0, 0.0)).xyz;
		feet.y += hill;
	}
	own_spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float away = -(VIEW_MATRIX * vec4(feet, 1.0)).z;
	nearer = 1.0 - margin / max(away, margin * 2.0);
}

void fragment() {
	vec2 at = vec2(mirrored > 0.5 ? 1.0 - UV.x : UV.x, UV.y);
	// Lo stesso taglio del nemico.
	if (layer < 0.0 ? length(UV * 2.0 - 1.0) > 1.0 : texture(sprites, vec3(at, layer)).a < 0.5) {
		discard;
	}
	if (is_buried(own_spot)) {
		discard;
	}
	DEPTH = nearer_depth(VERTEX, nearer, PROJECTION_MATRIX);
	ALBEDO = flat_color.rgb;
	ALPHA = flat_color.a;
	if (layer >= 0.0 && has_eyes > 0.5 && texture(eye_masks, vec3(at, layer)).r > EYE_FROM) {
		ALBEDO = eye_color;
		ALPHA = 1.0;
	}
}
