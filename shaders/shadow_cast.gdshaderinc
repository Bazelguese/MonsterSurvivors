// L'ombra a terra di una figura piatta in piedi (sprite, disco, domatore).
// La figura sta su un cartoncino inclinato come la camera: per ogni suo punto
// si calcola quanto è alto sul cartoncino, e l'ombra di quel punto finisce
// sul terreno, spostata di "shadow_reach" per ogni unità di altezza. Così
// l'ombra parte dai piedi, si allunga sempre dalla stessa parte qualunque sia
// l'inclinazione della camera, e segue la figura quando salta, si piega o cade.
// Con un rilievo la figura parte dalla quota dei suoi piedi (feet_height) e
// l'ombra si posa sul pendio punto per punto.
#include "res://shaders/terrain.gdshaderinc"

// Seno e coseno dell'inclinazione del cartoncino (quella della camera). Per
// un cartoncino dritto in piedi: 0 e 1.
uniform vec2 view_tilt = vec2(0.0, 1.0);
// Seno e coseno di quanto è girata la camera a destra o sinistra (solo nel
// Focus e nella raffica): il cartoncino è girato come lei, e la sua pendenza
// va da quella parte. L'ombra resta fissa nel mondo, come sotto un sole vero.
uniform vec2 view_turn = vec2(0.0, 1.0);
// Di quanto si sposta l'ombra sul terreno (x, z) per ogni unità di altezza.
uniform vec2 shadow_reach = vec2(0.5, 0.3);
uniform vec4 shadow_color : source_color = vec4(0.0, 0.0, 0.0, 0.3);
// A che altezza sta l'ombra: un filo sopra il terreno.
uniform float ground_height = 0.02;

// Sotto questa inclinazione (coseno) la camera guarda quasi a piombo: non si
// divide per un numero troppo piccolo.
const float MIN_TILT_COS = 0.15;

// Dove cade a terra l'ombra di un punto della figura (coordinate del mondo).
vec3 shadow_point(vec3 world, float feet_height) {
	float high = max(world.y - feet_height, 0.0) / max(view_tilt.y, MIN_TILT_COS);
	float lean = view_tilt.x * high;
	vec2 fallen = world.xz + view_turn * lean + shadow_reach * high;
	return vec3(fallen.x, ground_at(fallen) + ground_height, fallen.y);
}

// Gli appoggi (scripts/ui/footing.gd): quanto in alto è disegnato, da sinistra a destra, il punto in cui la
// figura tocca terra. Una zampa disegnata più in alto è più lontana, non sospesa: la sua ombra parte dal
// terreno che si vede lì dietro. Senza appoggi (0) tutta la figura poggia sulla riga più bassa.
uniform int footings = 0;
uniform float footing[33];
// Fra i piedi, a terra, e quanto è largo il disegno.
uniform vec3 footing_at = vec3(0.0);
uniform float footing_wide = 1.0;
// L'appoggio medio: vale per il corpo. Quello di ogni zampa conta solo vicino a terra, fino a quest'altezza
// (parti del disegno), se no una figura vista di sbieco farebbe un'ombra schiacciata in una riga.
uniform float footing_mean = 0.0;
// Quanto contano gli appoggi (0-1): chi è mezzo sotto terra non ne ha più.
uniform float footing_share = 1.0;
const float FOOTING_FADES = 0.3;

vec3 planted_point(vec3 world, float feet_height, vec3 eye) {
	if (footings < 2) {
		return shadow_point(world, feet_height);
	}
	vec3 right = vec3(view_turn.y, 0.0, -view_turn.x);
	vec3 up = vec3(-view_tilt.x * view_turn.x, view_tilt.y, -view_tilt.x * view_turn.y);
	float last = float(footings - 1);
	float across = clamp((dot(world - footing_at, right) / footing_wide + 0.5) * last, 0.0, last);
	int k = min(int(across), footings - 2);
	float low = mix(footing[k], footing[k + 1], across - float(k)) * footing_wide;
	float along = (world.y - feet_height) / max(view_tilt.y, MIN_TILT_COS);
	low *= footing_share;
	low = mix(low, footing_mean * footing_share * footing_wide, smoothstep(0.0, FOOTING_FADES, (along - low) / footing_wide));
	float high = along - low;
	vec3 foot = world - up * high;
	vec2 fallen = foot.xz + (foot.xz - eye.xz) * (foot.y - feet_height) / max(eye.y - foot.y, 0.3) + shadow_reach * max(high, 0.0);
	return vec3(fallen.x, ground_at(fallen) + ground_height, fallen.y);
}
