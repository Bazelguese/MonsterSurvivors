// La Terra intatta (passo T1): quello che terra, piante, alberi e pietre hanno in comune. Le tabelle le
// sforna tools/wilds_bake.py, i numeri li mette WildsLand (data/config/wilds.tres).
#include "res://shaders/terrain.gdshaderinc"
// ground: strada (0 = in mezzo, 1 = a 16 unità), quanto è canyon (0,5 = l'orlo), terra bruciata.
uniform sampler2D ground_map : filter_linear_mipmap, repeat_disable;
// lands: Bosco vecchio, Costa, le terre a est (0,5) e il bosco rosso (1).
uniform sampler2D lands_map : filter_linear_mipmap, repeat_disable;
// light: sole, riparo, ombra delle chiome.
uniform sampler2D light_map : filter_linear_mipmap, repeat_disable;
uniform sampler2D normal_map : filter_linear_mipmap, repeat_disable;
uniform float clock = 0.0;
uniform vec3 sun_way = vec3(-0.66, 0.66, 0.37);
uniform vec3 sun_color : source_color = vec3(1.0);
uniform vec3 shade_color : source_color = vec3(0.5);
// L'aria: colore vicino all'orizzonte e verso il sole, dove comincia, in quanto spazio si riempie, quanto al massimo.
uniform vec3 haze_color : source_color = vec3(0.7);
uniform vec3 haze_sun : source_color = vec3(0.9);
// 1 = la luce segue l'ora (di notte); 0 = i colori di giorno, che la luce ce l'hanno già dentro.
uniform float hour_light = 0.0;
uniform float haze_from = 60.0;
uniform float haze_span = 900.0;
uniform float haze_most = 0.9;
// Nel bosco l'aria è più verde e più vicina.
uniform vec3 wood_air : source_color = vec3(0.4, 0.5, 0.35);
uniform float in_woods = 0.0;
// La notte del Bosco (0 = la Terra intatta di giorno): a terra terriccio, muschio, foglie, funghi. I colori
// arrivano dalle ore (WildsHourData); dream = quanto fanno luce funghi e fiori.
uniform int enchanted = 0;
uniform float dream = 0.0;
uniform vec3 mist_color : source_color = vec3(0.3);
uniform float mist_most = 0.0;
uniform vec3 glow_color : source_color = vec3(0.3, 0.9, 0.8);
uniform vec3 moss_low : source_color = vec3(0.1);
uniform vec3 moss_high : source_color = vec3(0.3);

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vnoise(p) * 0.55 + vnoise(p * 2.1 + 7.3) * 0.3 + vnoise(p * 4.7 + 1.7) * 0.15; }
#include "res://shaders/moor_change.gdshaderinc"
// I colori di quello che cambia sono pensati per la brughiera, senza la luce della notte sopra: qui si schiariscono.
uniform float change_gain = 1.35;
uniform float quarter_gain = 1.75;

vec2 map_uv(vec2 p) { return (clamp((p - terrain_rect.xy) / terrain_rect.zw, 0.0, 1.0) * (terrain_grid - 1.0) + 0.5) / terrain_grid; }

// Il temporale, come in moor.gdshaderinc: dove (x, z, raggio), quanto, e il lampo.
uniform vec4 storm = vec4(0.0);
uniform float storm_flash = 0.0;
float storm_light(vec2 p) {
	float s = 0.0;
	float d = distance(p, storm.xy);
	if (storm.w > 0.0 && d < storm.z + 14.0) { s = storm.w * smoothstep(storm.z + 4.0, storm.z - 8.0, d + (vnoise(p * 0.06 + clock * 0.12) - 0.5) * 18.0); }
	float roll = s > 0.0 ? vnoise(p * 0.07 + vec2(clock * 0.55, clock * 0.2)) : 0.0;
	return mix(1.0, 0.56 + 0.26 * smoothstep(0.35, 0.65, roll), s * 0.85) + storm_flash * (0.25 + 0.55 * s);
}

// La foschia della notte, a banchi e bassa: sta ai piedi degli alberi e mai addosso a chi guarda.
float mist_at(vec3 world, vec3 eye) {
	float d = length(world - eye);
	if (mist_most <= 0.0 || d < 9.0) { return 0.0; }
	float bank = smoothstep(0.36, 0.66, fbm(world.xz * 0.032 + vec2(clock * 0.012, 3.0)));
	return mist_most * bank * smoothstep(3.6, 0.2, world.y - ground_at(world.xz)) * smoothstep(9.0, 38.0, d);
}

// mist = mist_at, che piante e alberi contano una volta per punto e non per pixel.
vec3 aired_in(vec3 c, vec3 world, vec3 eye, float mist) {
	c *= storm_light(world.xz);
	vec3 ray = world - eye;
	float d = length(ray);
	ray /= max(d, 0.001);
	float much = haze_most * (1.0 - exp(-pow(max(d - haze_from, 0.0) / haze_span, 1.15)));
	vec3 air = mix(haze_color, haze_sun, pow(max(dot(ray, sun_way), 0.0), 3.0));
	c = mix(c, air, much);
	float near = in_woods * 0.55 * (1.0 - exp(-max(d - 22.0, 0.0) / 110.0)) * smoothstep(420.0, 90.0, d);
	return mix(mix(c, wood_air, near), mist_color, mist);
}
vec3 aired(vec3 c, vec3 world, vec3 eye) { return aired_in(c, world, eye, mist_at(world, eye)); }
// Le pozze (Fonte calda, Torbiera): x, z, raggio (0 = non c'è), e com'è, come in moor_ground: 0 acqua, sotto zero
// acqua che bolle, 1 fango, 2 fango secco.
uniform vec4 pools[9];
// Le terre malate della notte (ZonesWood): x, z, raggio (0 = non c'è), fin dove è arrivata la guarigione.
const int SICK = 5;
uniform vec4 sick[SICK];
// Quanto qui la terra è malata (0-1), e la cresta dell'onda che la guarisce. wide = quanto più in là arriva.
vec2 sickness(vec2 p, float wide) {
	vec2 most = vec2(0.0);
	for (int k = 0; k < SICK; k++) {
		if (sick[k].z <= 0.0) { continue; }
		float d = distance(p, sick[k].xy);
		if (d > sick[k].z + wide + 10.0) { continue; }
		d += (vnoise(p * 0.16 + 70.0) - 0.5) * 9.0 + (vnoise(p * 0.7) - 0.5) * 3.0;
		float inside = smoothstep(sick[k].z + wide + 2.0, sick[k].z + wide - 4.0, d);
		float healed = sick[k].w > 0.0 ? smoothstep(sick[k].w + 0.8, sick[k].w - 0.8, d) : 0.0;
		most = max(most, vec2(inside * (1.0 - healed), sick[k].w > 0.0 ? inside * smoothstep(1.6, 0.0, abs(d - sick[k].w)) : 0.0));
	}
	return most;
}
// Quanto qui la terra di una roccaforte è già guarita (0-1).
float healed(vec2 p) {
	float most = 0.0;
	for (int k = 0; k < SICK; k++) {
		if (sick[k].w <= 0.0) { continue; }
		float d = distance(p, sick[k].xy);
		most = max(most, smoothstep(sick[k].z + 7.0, sick[k].z + 1.0, d) * smoothstep(sick[k].w + 0.8, sick[k].w - 0.8, d));
	}
	return most;
}
// Dove le piante crescono a gruppi: larghi (x) e stretti (y: i funghi; tools/wilds_bake.py ce li posa).
vec2 patches(vec2 p) { return vec2(vnoise(p * 0.055 + 33.0), vnoise(p * 0.12 + 71.0)); }
// Pieno sole o ombra, con un gradino netto.
vec3 lit_by(vec3 c, float light) { return c * mix(shade_color, sun_color, light); }
