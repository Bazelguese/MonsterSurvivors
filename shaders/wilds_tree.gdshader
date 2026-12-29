shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
#include "res://shaders/wilds.gdshaderinc"
#include "res://shaders/parted_way.gdshaderinc"
// Alberi (e, di notte nel Bosco, le cose a terra): facce piatte, foglie a pennellate. Colore del punto: rosso = foglia (0 corteccia), verde = riparo,
// blu = quanto lo muove il vento. Dati di ognuno (INSTANCE_CUSTOM): numero suo, di quale terra è.
// Di notte nel Bosco: pietra dei sassi, cappelli dei funghi.
uniform vec3 stone_low : source_color = vec3(0.2);
uniform vec3 stone_mid : source_color = vec3(0.4);
uniform vec3 stone_high : source_color = vec3(0.6);
uniform vec3 cap : source_color = vec3(0.6);
uniform vec3 bark_dark : source_color;
uniform vec3 bark_light : source_color;
uniform vec3 wood_leaf : source_color;
uniform vec3 wood_leaf_high : source_color;
uniform vec3 coast_leaf : source_color;
uniform vec3 coast_leaf_high : source_color;
uniform vec3 moor_leaf : source_color;
uniform vec3 moor_leaf_high : source_color;
uniform vec3 red_leaf : source_color;
uniform vec3 red_leaf_high : source_color;
uniform vec3 walker_at = vec3(0.0);
// Fin dove si vede la versione da vicino (o da dove comincia quella da lontano, sotto zero). 0 = sempre.
uniform float swap_at = 0.0;
varying vec3 wp;
varying float mist;
varying vec3 kind;
varying flat vec2 own;
varying float open_sun;
varying float above;
varying flat float ill;
// Il quarto che cambia: quanto, e il fuoco (quanto brucia, quanto gli è vicino, quanto è carbone).
varying flat float other;
varying flat vec3 burn;
// La chioma brucia più a lungo dell'erba: per quanta strada del fuoco.
const float CROWN_BURNS = 13.0;
// Le chiome si aprono attorno al domatore: fin dove del tutto, e fin dove un po' (0 = mai).
uniform vec2 opening = vec2(0.0);
// Da che altezza dell'albero si apre: sotto resta il tronco.
uniform float trunk_shown = 3.2;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float away = distance(foot.xz, CAMERA_POSITION_WORLD.xz) + h21(foot.xz) * 14.0;
	if ((swap_at > 0.0 && away > swap_at) || (swap_at < 0.0 && away <= -swap_at)) { wp = vec3(foot.x, -9999.0, foot.z); }
	kind = COLOR.rgb;
	above = wp.y - foot.y;
	ill = sickness(foot.xz, 22.0).x;
	own = INSTANCE_CUSTOM.xy;
	other = own.y > 1.5 && own.y < 2.5 ? quarter_at(foot.xz) : 0.0;
	burn = other > 0.5 ? blaze(foot.xz, CROWN_BURNS) : vec3(0.0);
	float wave = sin(clock * 1.3 + foot.x * 0.21 + foot.z * 0.13) * 0.7 + sin(clock * 2.9 + wp.x * 0.7 + wp.y * 0.4) * 0.3;
	wp.xz += vec2(0.8, 0.5) * wave * kind.b * 0.17;
	mist = above < 4.0 && wp.y > -999.0 ? mist_at(wp, CAMERA_POSITION_WORLD) : 0.0;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	open_sun = textureLod(light_map, map_uv(foot.xz), 0.0).r;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	if (in_the_way(wp, eye)) { discard; }
	// Quello che sta fra la camera e il domatore, o addosso alla camera, si dirada a scacchi.
	vec3 ray = walker_at - eye;
	float full = length(ray); ray /= full;
	vec3 to = wp - eye;
	float along = dot(to, ray);
	float near = length(to);
	float side = length(to - ray * along);
	float gap = along < full - 0.15 ? smoothstep(4.4, 2.6, side) : 0.0;
	gap = max(gap, smoothstep(6.5, 3.5, near));
	if (opening.y > 0.0 && eye.y > wp.y + 0.1) {
		// Dove finirebbe a terra questo sguardo: se è nel campo di battaglia, quello che copre si toglie.
		float ground_y = walker_at.y - 0.9;
		vec2 seen = eye.xz + to.xz * (eye.y - ground_y) / max(eye.y - wp.y, 0.1);
		// Guardando basso si apre meno: più in là resterebbero file di tronchi senza chioma.
		vec2 wide = opening * mix(0.42, 1.0, smoothstep(0.38, 0.72, -to.y / near));
		gap = max(gap, smoothstep(wide.y, wide.x, distance(seen, walker_at.xz)) * smoothstep(trunk_shown, trunk_shown + 1.2, above));
	}
	// Bruciata, la chioma è rada: restano ciuffi di carbone.
	if (burn.z > 0.0 && kind.r > 0.5 && vnoise(vec2(wp.x + wp.z, wp.y) * 1.1 + own.x * 9.0) < burn.z * 0.55) { discard; }
	vec2 dot_ = floor(FRAGCOORD.xy / 3.0);
	float dither = fract(dot(mod(dot_, 4.0), vec2(0.25, 0.5625)) + 0.11);
	if (gap * 1.05 > dither) { discard; }
	vec3 n = normalize(cross(dFdy(wp), dFdx(wp)));
	if (dot(n, eye - wp) < 0.0) { n = -n; }
	float grid = near < 60.0 ? 7.0 : 3.0;
	vec3 q = floor(wp * grid) / grid;
	// Le foglie seguono la faccia: niente strisce dove è in piedi.
	vec3 facing = abs(n);
	vec2 face = facing.y > 0.55 ? q.xz : (facing.x > facing.z ? q.zy : q.xy);
	if (enchanted > 0) { face = vec2(face.x * 0.8 + face.y * 0.6, (face.y * 0.8 - face.x * 0.6) * 1.9); }
	float dab = vnoise(face * 1.5 + 3.0) * 0.45 + vnoise(face * 3.9) * 0.55;
	vec3 c;
	float slant = dot(n, sun_way);
	if (enchanted > 0 && kind.r > 0.65 && kind.r < 0.85) {
		// Legno spaccato e gambi.
		c = lit_by(mix(bark_dark, bark_light * 1.5, step(0.45, fract(length(q.zy) * 5.0)) * 0.3 + kind.g * 0.5), 0.75);
	} else if (enchanted > 0 && kind.r > 0.4 && kind.r < 0.6) {
		c = mix(stone_low, stone_mid, smoothstep(0.1, 0.2, slant + (dab - 0.5) * 0.3));
		c = mix(c, stone_high, smoothstep(0.62, 0.68, slant + (dab - 0.5) * 0.3));
		c = mix(c, mix(moss_low, moss_high, smoothstep(0.4, 0.6, dab)), smoothstep(0.42, 0.5, n.y + (dab - 0.5) * 0.7) * 0.8 * (1.0 - ill));
		c = lit_by(c, smoothstep(0.05, 0.16, slant));
	} else if (enchanted > 0 && kind.r > 0.15 && kind.r < 0.35) {
		// I cappelli: più scuri all'orlo, con qualche macchia chiara; di notte fanno luce.
		vec3 tone = cap * mix(0.42, 1.0, smoothstep(0.10, 0.95, kind.g));
		tone = mix(tone, vec3(0.93, 1.0, 0.97), step(0.70, vnoise(wp.xz * 7.0 + own.x * 30.0)) * step(0.45, kind.g) * 0.75);
		c = mix(lit_by(tone, 0.8), tone * 1.1, dream * (1.0 - ill));
		c = mix(c, vec3(0.16, 0.13, 0.17), ill * 0.9);
	} else if (kind.r > 0.5) {
		float land = own.y;
		vec3 low = land < 0.5 ? coast_leaf : (land < 2.5 && land > 1.5 ? wood_leaf : (land > 9.5 ? red_leaf : moor_leaf));
		vec3 high = land < 0.5 ? coast_leaf_high : (land < 2.5 && land > 1.5 ? wood_leaf_high : (land > 9.5 ? red_leaf_high : moor_leaf_high));
		float tone = kind.g * 0.30 + dab * 0.86 + (own.x - 0.5) * 0.20 - 0.04;
		if (enchanted > 0) { tone = kind.g * 0.42 + dab * 0.34 + n.y * 0.20 + slant * 0.10 + (own.x - 0.5) * 0.16 + 0.03; }
		c = mix(low * 0.62, low, smoothstep(0.38, 0.42, tone));
		c = mix(c, mix(low, high, 0.6), smoothstep(0.58, 0.62, tone));
		c = mix(c, high, smoothstep(0.76, 0.80, tone));
		c = mix(c, mix(vec3(0.05, 0.042, 0.06), vec3(0.22, 0.17, 0.23), smoothstep(0.45, 0.75, tone)), ill * 0.92);
		if (other > 0.0) {
			vec3 leaf = mix(quarter_leaf_low * quarter_gain, quarter_leaf_high * 1.25, smoothstep(0.42, 0.72, tone));
			// In fiore e nell'acqua restano alberi del bosco; nell'infestato sono malati.
			c = mix(c, leaf, other * (quarter_kind == 3 ? 0.85 : 0.35) * (1.0 - ill));
			c = mix(c, vec3(0.055, 0.05, 0.052) + 0.07 * step(0.62, tone), burn.z);
		}
		float sun = smoothstep(0.02, 0.12, slant + (dab - 0.5) * 0.7) * mix(0.45, 1.0, open_sun);
		c = lit_by(c, sun) * mix(0.66, 1.06, kind.g);
	} else {
		float ring = vnoise(vec2((q.x + q.z) * 3.4, q.y * 0.55));
		c = mix(bark_dark, bark_light, smoothstep(0.42, 0.5, ring) * 0.6 + smoothstep(0.66, 0.72, ring) * 0.4);
		float up = n.y + (dab - 0.5) * 0.9;
		c = mix(c, mix(wood_leaf, wood_leaf_high, 0.35), smoothstep(0.42, 0.52, up) * step(kind.g, 0.75));
		if (enchanted > 0) {
			// Muschio sui tronchi: dalla parte del nord, fitto al piede e su quelli caduti.
			float side = dot(normalize(vec3(n.x, 0.0, n.z) + 0.001), vec3(0.6, 0.0, -0.8)) * 0.5 + 0.5;
			float grows = side * 0.75 + (vnoise(vec2((q.x + q.z) * 1.3, q.y * 0.7) + own.x * 20.0) - 0.5) * 1.2 + smoothstep(5.5, 0.2, above) * 0.42 + n.y * 0.4 - 0.62;
			c = mix(c, mix(moss_low, moss_high, smoothstep(0.35, 0.65, dab)), smoothstep(0.0, 0.05, grows) * 0.8 * (1.0 - ill));
		}
		c = lit_by(c, smoothstep(0.05, 0.16, slant) * mix(0.3, 0.9, open_sun)) * mix(0.75, 1.0, kind.g);
	}
	if (burn.x > 0.0 || burn.y > 0.0) {
		// Le fiamme salgono dal piede mentre il fuoco arriva, poi avvolgono la chioma.
		float lick = vnoise(vec2((q.x + q.z) * 0.9, q.y * 0.55 - clock * 3.2)) * 0.6 + vnoise(vec2((q.x - q.z) * 2.1, q.y * 1.3 - clock * 6.0)) * 0.4;
		float climbs = burn.x > 0.0 ? 1.0 : smoothstep(burn.y * 11.0, burn.y * 11.0 - 3.0, above) * step(0.05, burn.y);
		float on = step(1.0 - climbs * mix(0.52, 0.74, kind.r) * max(burn.x, 0.75), lick + (kind.r > 0.5 ? 0.12 : 0.0));
		vec3 hot = mix(vec3(0.72, 0.12, 0.03), quarter_glow, smoothstep(0.44, 0.52, lick));
		hot = mix(hot, vec3(1.0, 0.86, 0.38), smoothstep(0.62, 0.68, lick));
		c = mix(c + quarter_glow * 0.16 * climbs, hot, on);
	}
	// Dopo, qualche brace fra i rami.
	c = mix(c, quarter_glow, burn.z * step(0.80, h21(floor(q.xy * 2.0) + floor(q.z * 2.0))) * step(0.2, sin(clock * 2.0 + dab * 40.0)) * 0.8);
	ALBEDO = aired_in(c, wp, eye, mist);
}
