// L'ombra a terra di una figura piatta in piedi (sprite, disco, domatore).
// La figura sta su un cartoncino inclinato come la camera: per ogni suo punto
// si calcola quanto è alto sul cartoncino, e l'ombra di quel punto finisce
// sul terreno, spostata di "shadow_reach" per ogni unità di altezza. Così
// l'ombra parte dai piedi, si allunga sempre dalla stessa parte qualunque sia
// l'inclinazione della camera, e segue la figura quando salta, si piega o cade.

// Seno e coseno dell'inclinazione del cartoncino (quella della camera). Per
// un cartoncino dritto in piedi: 0 e 1.
uniform vec2 view_tilt = vec2(0.0, 1.0);
// Di quanto si sposta l'ombra sul terreno (x, z) per ogni unità di altezza.
uniform vec2 shadow_reach = vec2(0.5, 0.3);
uniform vec4 shadow_color : source_color = vec4(0.0, 0.0, 0.0, 0.3);
// A che altezza sta l'ombra: un filo sopra il terreno.
uniform float ground_height = 0.02;

// Sotto questa inclinazione (coseno) la camera guarda quasi a piombo: non si
// divide per un numero troppo piccolo.
const float MIN_TILT_COS = 0.15;

// Dove cade a terra l'ombra di un punto della figura (coordinate del mondo).
vec3 shadow_point(vec3 world) {
	float high = max(world.y, 0.0) / max(view_tilt.y, MIN_TILT_COS);
	return vec3(world.x + shadow_reach.x * high, ground_height, world.z + view_tilt.x * high + shadow_reach.y * high);
}
