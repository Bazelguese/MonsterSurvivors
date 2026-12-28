shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
#include "res://shaders/wilds.gdshaderinc"
// Alberi: facce piatte, foglie a pennellate. Colore del punto: rosso = foglia (0 corteccia), verde = riparo,
// blu = quanto lo muove il vento. Dati di ognuno (INSTANCE_CUSTOM): numero suo, di quale terra è.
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
varying vec3 kind;
varying flat vec2 own;
varying float open_sun;
varying float above;
varying flat float ill;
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
	float wave = sin(clock * 1.3 + foot.x * 0.21 + foot.z * 0.13) * 0.7 + sin(clock * 2.9 + wp.x * 0.7 + wp.y * 0.4) * 0.3;
	wp.xz += vec2(0.8, 0.5) * wave * kind.b * 0.17;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	open_sun = textureLod(light_map, map_uv(foot.xz), 0.0).r;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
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
	float dab = vnoise(face * 1.5 + 3.0) * 0.45 + vnoise(face * 3.9) * 0.55;
	vec3 c;
	float slant = dot(n, sun_way);
	if (kind.r > 0.5) {
		float land = own.y;
		vec3 low = land < 0.5 ? coast_leaf : (land < 2.5 && land > 1.5 ? wood_leaf : (land > 9.5 ? red_leaf : moor_leaf));
		vec3 high = land < 0.5 ? coast_leaf_high : (land < 2.5 && land > 1.5 ? wood_leaf_high : (land > 9.5 ? red_leaf_high : moor_leaf_high));
		float tone = kind.g * 0.30 + dab * 0.86 + (own.x - 0.5) * 0.20 - 0.04;
		c = mix(low * 0.62, low, smoothstep(0.38, 0.42, tone));
		c = mix(c, mix(low, high, 0.6), smoothstep(0.58, 0.62, tone));
		c = mix(c, high, smoothstep(0.76, 0.80, tone));
		c = mix(c, mix(vec3(0.05, 0.042, 0.06), vec3(0.22, 0.17, 0.23), smoothstep(0.45, 0.75, tone)), ill * 0.92);
		float sun = smoothstep(0.02, 0.12, slant + (dab - 0.5) * 0.7) * mix(0.45, 1.0, open_sun);
		c = lit_by(c, sun) * mix(0.66, 1.06, kind.g);
	} else {
		float ring = vnoise(vec2((q.x + q.z) * 3.4, q.y * 0.55));
		c = mix(bark_dark, bark_light, smoothstep(0.42, 0.5, ring) * 0.6 + smoothstep(0.66, 0.72, ring) * 0.4);
		float up = n.y + (dab - 0.5) * 0.9;
		c = mix(c, mix(wood_leaf, wood_leaf_high, 0.35), smoothstep(0.42, 0.52, up) * step(kind.g, 0.75));
		c = lit_by(c, smoothstep(0.05, 0.16, slant) * mix(0.3, 0.9, open_sun)) * mix(0.75, 1.0, kind.g);
	}
	ALBEDO = aired(c, wp, eye);
}
