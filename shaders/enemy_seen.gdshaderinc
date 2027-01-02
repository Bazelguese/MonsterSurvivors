// Quello che un nemico fa vedere addosso per ciò che gli sta attorno: la luce degli effetti vicini e, nella
// raffica, la trasparenza a puntini di chi copre la scena. In comune fra l'orda (enemy_disc) e i corpi con le
// ossa degli élite (elite_body): gli stessi numeri devono arrivare a tutti e due.

// Nel patto la folla si vede solo dalla parte ancora corrotta (torn_free).
#include "res://shaders/torn.gdshaderinc"

// La luce degli effetti a volume: per ognuna dove sta sul terreno (x, z) e fin
// dove arriva, e il suo colore già moltiplicato per la forza del momento.
const int LIGHTS = 8;
uniform vec3 light_spots[8];
uniform vec3 light_glows[8];
uniform float light_gain = 0.0;

// La raffica (2026-12-04, Davide: coi tanti nemici la scena era confusa): il
// protagonista è un tratto da focus_a a focus_b (il mostro che lancia e la sua
// area, nel mondo), largo area_radius. I nemici fuori dall'area che stanno tra
// la camera e il protagonista diventano trasparenti a puntini (see_through_share
// = quota di puntini tolti); tondini e rombo restano solo entro icon_radius dal
// tratto. burst_amount: 0 = spento (gioco normale e Focus), 1 = acceso.
uniform float burst_amount = 0.0;
uniform vec3 focus_a = vec3(0.0);
uniform vec3 focus_b = vec3(0.0);
uniform float area_radius = 0.0;
uniform float clear_radius = 0.0;
uniform float icon_radius = 0.0;
uniform float see_through_share = 0.0;
// Da quanto più avanti del protagonista (unità) un nemico lo copre.
uniform float front_gap = 0.3;
// Nelle scene niente segni sopra i nemici: 1 = spenti.
uniform float icons_off = 0.0;
// Soglie di una griglia 4x4 per i puntini (sparisce prima chi ha la soglia bassa).
const float DITHER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);


// Quanta luce prende chi sta in base (nel mondo, ai suoi piedi).
vec3 light_near(vec3 base) {
	vec3 lit = vec3(0.0);
	for (int k = 0; k < LIGHTS; k++) {
		float near = clamp(1.0 - distance(base.xz, light_spots[k].xy) / max(light_spots[k].z, 0.001), 0.0, 1.0);
		lit += light_glows[k] * near * near;
	}
	return lit * light_gain;
}

// Quanto è trasparente chi sta in base ed è grande quad_side (0 = per niente), e se mostra i suoi segni.
float burst_hides(vec3 base, float quad_side, mat4 view, out float icons_shown) {
	icons_shown = 1.0 - icons_off;
	float see_through = 0.0;
	if (burst_amount > 0.0) {
		vec2 along = focus_b.xz - focus_a.xz;
		float t = clamp(dot(base.xz - focus_a.xz, along) / max(dot(along, along), 1e-6), 0.0, 1.0);
		float ground = distance(base.xz, focus_a.xz + along * t);
		icons_shown = ground <= icon_radius ? 1.0 : 1.0 - burst_amount;
		// Visto dalla camera: sta davanti al protagonista e lo copre?
		vec3 pv = (view * vec4(base, 1.0)).xyz;
		vec3 av = (view * vec4(focus_a, 1.0)).xyz;
		vec3 bv = (view * vec4(focus_b, 1.0)).xyz;
		vec2 s = pv.xy / max(-pv.z, 0.01);
		vec2 sa = av.xy / max(-av.z, 0.01);
		vec2 sb = bv.xy / max(-bv.z, 0.01);
		vec2 sab = sb - sa;
		float u = clamp(dot(s - sa, sab) / max(dot(sab, sab), 1e-8), 0.0, 1.0);
		float subject_z = mix(av.z, bv.z, u);
		float reach = clear_radius / max(-subject_z, 0.01) + quad_side * 0.5 / max(-pv.z, 0.01);
		bool in_front = pv.z > subject_z + front_gap;
		if (in_front && ground > area_radius && distance(s, sa + sab * u) < reach) {
			see_through = burst_amount;
		}
		// Nelle scene sparisce anche chi, di lato, finirebbe in primo piano.
		if (icons_off > 0.5 && pv.z > subject_z * 0.72) {
			see_through = burst_amount;
		}
	}
	return see_through;
}
