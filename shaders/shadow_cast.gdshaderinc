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
