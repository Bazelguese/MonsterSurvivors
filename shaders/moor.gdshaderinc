// La brughiera (docs/PIANO_ZONE.md): quello che terreno, piante e
// rocce hanno in comune. I posti, i sentieri e l'orologio li mette ZonesMoor.
#include "res://shaders/terrain.gdshaderinc"
const int PLACES = 5;
const int ROADS = 10;
// I posti e i sentieri più vicini al domatore. Un posto: x, z, raggio del prato battuto, fin dove è arrivata l'onda del verde.
uniform vec4 places[PLACES];
uniform int place_count = 0;
// Un sentiero: da (x, z) a (z, w).
uniform vec4 roads[ROADS];
uniform int road_count = 0;
// I tratti liberi (ZonesRoads), e quanto sono già larghi.
uniform vec4 green_roads[ROADS];
uniform float green_wide[ROADS];
uniform int green_count = 0;
// Il bordo della mappa, oltre cui è tutto foschia: lo dice ZonesMoor (chi non lo sa non ne ha).
uniform float half_side = 100000.0;
uniform float clock = 0.0;
uniform float cloud_dark = 0.45;
uniform vec3 fog_color : source_color = vec3(0.1);
// L'ora del giorno (ZonesHourData.tint): per quanto si moltiplica chi ha un colore suo.
uniform vec3 day_tint = vec3(1.0);
uniform vec2 fog_span = vec2(30.0, 66.0);

// Dove sbuca il gigante alle 20:00 le costruzioni sprofondano: x, z, raggio, di quanto sono scese.
uniform vec4 sunk = vec4(0.0);
float sunken(vec2 p) { return distance(p, sunk.xy) < sunk.z ? sunk.w : 0.0; }

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vnoise(p) * 0.55 + vnoise(p * 2.1 + 7.3) * 0.3 + vnoise(p * 4.7 + 1.7) * 0.15; }

// Quanto il posto è libero (0-1), e la cresta dell'onda che avanza.
vec2 freed(vec2 p) {
	vec2 most = vec2(0.0);
	float ragged = (vnoise(p * 0.7) - 0.5) * 3.0;
	for (int k = 0; k < place_count; k++) {
		if (places[k].w <= 0.0) { continue; }
		float d = distance(p, places[k].xy) + ragged - places[k].w;
		most = max(most, vec2(smoothstep(0.8, -0.8, d), smoothstep(1.6, 0.0, abs(d))));
	}
	// Una strada libera: verde, con la cresta solo mentre si allarga (sotto zero = ha finito).
	for (int k = 0; k < green_count; k++) {
		vec2 a = green_roads[k].xy; vec2 along = green_roads[k].zw - a;
		float t = clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0);
		float d = distance(p, a + along * t) + ragged - abs(green_wide[k]);
		most = max(most, vec2(smoothstep(0.8, -0.8, d), green_wide[k] > 0.0 ? 0.35 * smoothstep(1.2, 0.0, abs(d)) : 0.0));
	}
	return most;
}
#include "res://shaders/moor_change.gdshaderinc"
// Quanto manca al bordo del sentiero più vicino e del prato battuto più vicino
// (sotto zero = dentro). I sentieri serpeggiano.
vec2 trodden(vec2 p) {
	vec2 q = p + (vec2(vnoise(p * 0.03), vnoise(p * 0.03 + 9.0)) - 0.5) * 16.0;
	float way = 1000.0;
	for (int k = 0; k < road_count; k++) {
		vec2 ab = roads[k].zw - roads[k].xy;
		float at = clamp(dot(q - roads[k].xy, ab) / dot(ab, ab), 0.0, 1.0);
		way = min(way, distance(q, roads[k].xy + ab * at));
	}
	float yard = 1000.0;
	for (int k = 0; k < place_count; k++) { yard = min(yard, distance(p, places[k].xy) - places[k].z); }
	return vec2(way - 1.7, yard);
}
// Il temporale: x, z, raggio, quanto c'è (0-1); quanto accende il lampo di adesso.
uniform vec4 storm = vec4(0.0);
uniform float storm_flash = 0.0;
// Quanto qui si è sotto le sue nuvole (0-1): il bordo è a sbuffi che corrono.
float stormy(vec2 p) {
	if (storm.w <= 0.0) { return 0.0; }
	float d = distance(p, storm.xy);
	if (d > storm.z + 14.0) { return 0.0; }
	return storm.w * smoothstep(storm.z + 4.0, storm.z - 8.0, d + (vnoise(p * 0.06 + clock * 0.12) - 0.5) * 18.0);
}
float sky_light(vec2 p, float open) {
	float c = fbm(p * 0.045 + vec2(clock * 0.16, clock * 0.05));
	float light = mix(1.0 - cloud_dark * smoothstep(0.42, 0.56, c), 1.12, open * 0.7);
	float s = stormy(p);
	// Sotto il temporale le nuvole corrono più in fretta, fitte e scure.
	float roll = s > 0.0 ? vnoise(p * 0.07 + vec2(clock * 0.55, clock * 0.2)) : 0.0;
	return mix(light, 0.56 + 0.26 * smoothstep(0.35, 0.65, roll), s * 0.85) + storm_flash * (0.25 + 0.55 * s);
}
// La nebbia: con la distanza da chi guarda, e oltre il bordo della mappa.
vec3 aired(vec3 c, float far, vec2 p) {
	float out_there = max(abs(p.x), abs(p.y)) - half_side;
	return mix(c, fog_color, max(smoothstep(fog_span.x, fog_span.y, far) * 0.9, smoothstep(0.0, 20.0, out_there)));
}
