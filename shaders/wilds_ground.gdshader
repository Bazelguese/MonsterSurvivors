shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://shaders/wilds.gdshaderinc"
// La terra: anelli di riquadri attorno a chi guarda, fitti vicino e radi lontano. Verso l'orlo di ogni anello
// le quote diventano quelle dell'anello dopo, così non restano fessure.
uniform vec2 ring_center = vec2(0.0);
instance uniform float step_size = 2.0;
instance uniform float half_size = 256.0;
uniform float sea_level = -85.0;
uniform vec3 soil : source_color;
uniform vec3 grass_low : source_color;
uniform vec3 grass_high : source_color;
uniform vec3 coast_low : source_color;
uniform vec3 coast_high : source_color;
uniform vec3 wood_soil : source_color;
uniform vec3 wood_low : source_color;
uniform vec3 wood_high : source_color;
uniform vec3 east_low : source_color;
uniform vec3 east_high : source_color;
uniform vec3 red_low : source_color;
uniform vec3 red_high : source_color;
uniform vec3 path_color : source_color;
uniform vec3 band_a : source_color;
uniform vec3 band_b : source_color;
uniform vec3 band_c : source_color;
uniform vec3 dust : source_color;
uniform vec3 cliff : source_color;
uniform vec3 petal_a : source_color;
uniform vec3 petal_b : source_color;
uniform vec3 petal_c : source_color;
uniform vec3 pool_deep : source_color = vec3(0.06, 0.20, 0.27);
uniform vec3 pool_light : source_color = vec3(0.32, 0.62, 0.68);
uniform vec3 mud_deep : source_color = vec3(0.13, 0.09, 0.06);
uniform vec3 mud_light : source_color = vec3(0.36, 0.26, 0.16);
uniform vec3 sick_dark : source_color = vec3(0.20, 0.18, 0.19);
uniform vec3 sick_light : source_color = vec3(0.50, 0.46, 0.44);
uniform vec3 sick_vein : source_color = vec3(0.50, 0.24, 0.42);
varying vec3 wp;

float smooth_ground(vec2 p, float s) {
	vec2 q = p / s; vec2 i = floor(q) * s; vec2 f = fract(q);
	return mix(mix(ground_at(i), ground_at(i + vec2(s, 0.0)), f.x), mix(ground_at(i + vec2(0.0, s)), ground_at(i + vec2(s, s)), f.x), f.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 off = abs(wp.xz - ring_center) / half_size;
	float far = smoothstep(0.72, 0.96, max(off.x, off.y));
	float here = ground_at(wp.xz);
	if (far > 0.0) { here = mix(here, smooth_ground(wp.xz + 0.001, step_size * 2.0), far); }
	wp.y = here;
	VERTEX.y = here;
}

#include "res://shaders/moor_new_ground.gdshaderinc"

void fragment() {
	float away = length(wp - CAMERA_POSITION_WORLD);
	// Pennellate a quadretti: piccoli vicino, più grandi lontano, dove sparirebbero.
	float grid = away < 60.0 ? 10.0 : (away < 170.0 ? 5.0 : (away < 520.0 ? 2.0 : 0.8));
	vec2 p = floor(wp.xz * grid) / grid;
	vec2 uv = map_uv(wp.xz);
	vec3 g = texture(ground_map, uv).rgb;
	vec3 where_ = texture(lands_map, uv).rgb;
	vec3 light = texture(light_map, uv).rgb;
	vec3 n = normalize(texture(normal_map, uv).rgb * 2.0 - 1.0);
	float grain = h21(p);
	float wide = fbm(p * 0.045);
	float m = fbm(p * 0.9 + 20.0);
	float streak = vnoise(vec2(p.x * 2.4 + p.y * 0.6, p.y * 0.9) * 1.6);
	float k = fbm(p * 0.16) * 0.7 + m * 0.3 + (streak - 0.5) * 0.16 + (wide - 0.5) * 0.25;
	// Che terra è: i bordi fra una e l'altra sono frastagliati.
	float edge = (m - 0.5) * 0.7;
	float wood = smoothstep(0.42, 0.58, where_.r + edge);
	float coast = smoothstep(0.42, 0.58, where_.g + edge);
	float red = smoothstep(0.70, 0.80, where_.b + edge * 0.3);
	float east = smoothstep(0.22, 0.30, where_.b + edge * 0.3) * (1.0 - red);
	vec3 dark = mix(mix(mix(mix(soil, soil * 1.15, coast), wood_soil, wood), east_low * 0.72, east), red_low * 0.7, red);
	vec3 low = mix(mix(mix(mix(grass_low, coast_low, coast), wood_low, wood), east_low, east), red_low, red);
	vec3 high = mix(mix(mix(mix(grass_high, coast_high, coast), wood_high, wood), east_high, east), red_high, red);
	vec3 c = mix(dark, low, smoothstep(0.33, 0.37, k));
	c = mix(c, mix(low, high, 0.5), smoothstep(0.46, 0.48, k));
	c = mix(c, high, smoothstep(0.57, 0.59, k) * 0.9);
	// Foglie cadute nel bosco; petali sulla costa, a macchie di un colore per volta.
	if (away < 130.0) {
		float leaves = wood * step(0.90, grain) * step(0.42, m);
		c = mix(c, mix(vec3(0.36, 0.21, 0.09), vec3(0.62, 0.38, 0.13), step(0.955, grain)), leaves);
		float bed = coast * smoothstep(0.50, 0.60, vnoise(p * 0.11 + 17.0));
		vec2 cell = floor(p * 2.5);
		vec2 bloom = abs(p - (cell + 0.3 + 0.4 * vec2(h21(cell + 2.0), h21(cell + 5.0))) / 2.5);
		float petal = step(bloom.x + bloom.y, 0.14) * step(1.0 - 0.6 * bed, h21(cell + 0.3));
		float who = vnoise(p * 0.07 + 60.0);
		c = mix(c, who < 0.42 ? petal_a : (who < 0.60 ? petal_b : petal_c), petal);
	} else {
		// Da lontano i fiori sono una macchia di colore.
		float bed = coast * smoothstep(0.50, 0.60, vnoise(p * 0.11 + 17.0)) * step(0.62, grain);
		float who = vnoise(p * 0.07 + 60.0);
		c = mix(c, who < 0.42 ? petal_a : (who < 0.60 ? petal_b : petal_c), bed * 0.55);
	}
	// Il quarto che cambia, solo dove è bosco e la terra non è già guarita.
	float well = away < 200.0 ? healed(p) : 0.0;
	float other = quarter_at(p) * wood * (1.0 - well);
	vec3 burn = vec3(0.0);
	vec4 strange = vec4(0.0);
	if (other > 0.0) {
		burn = flames(p);
		strange = quarter_ground(p, k, grain, streak, burn);
		strange.rgb *= mix(quarter_gain, 1.0, strange.w);
		c = mix(c, strange.rgb, other);
		strange.w *= other;
	}
	// La strada.
	float road = g.r * 16.0 + (m - 0.5) * 3.4;
	float bare = smoothstep(4.4, 3.4, road);
	vec3 worn = mix(path_color, path_color * 0.86, wood * 0.6) * (0.90 + 0.18 * step(0.5, streak) - 0.12 * step(0.9, grain));
	if (quarter_kind == 2) { worn = mix(worn, mix(worn * 0.6, strange.rgb, step(k, 0.45)), other); }
	c = mix(c, worn, bare * 0.94 * (1.0 - step(0.02, burn.x) * other));
	// La terra malata: cenere e spaccature, con un filo viola dentro; dove guarisce corre un orlo di luce.
	vec2 ill = away < 160.0 ? sickness(p, 5.0) : vec2(0.0);
	if (ill.x > 0.0) {
		vec3 ash = mix(sick_dark, sick_light, smoothstep(0.38, 0.42, k) * 0.4 + smoothstep(0.55, 0.59, k) * 0.6);
		ash = mix(ash, sick_light * 1.25, bare * 0.35);
		float crack = abs(vnoise(p * 0.55 + vec2(vnoise(p * 1.6), vnoise(p * 1.6 + 5.0)) * 0.9 + 12.0) - 0.5);
		float deep = smoothstep(0.42, 0.62, vnoise(p * 0.09 + 31.0));
		ash = mix(ash, sick_dark * 0.6, smoothstep(0.045, 0.03, crack) * deep);
		ash = mix(ash, sick_vein, smoothstep(0.013, 0.007, crack) * step(0.75, deep) * 0.8);
		c = mix(c, ash, step(0.5, ill.x + (grain - 0.5) * 0.5) * 0.94);
	}
	// Il fuoco si vede anche sulla terra malata: scotta pure lì.
	if (quarter_kind == 1) { c = mix(c, strange.rgb, step(0.02, burn.x) * strange.w); }
	// L'arena di un ostacolo rotto; quando la roccaforte è libera il verde se la riprende.
	vec2 anew = away < 160.0 ? changed(p) * (1.0 - well) : vec2(0.0);
	vec4 fresh = vec4(0.0);
	if (anew.x > 0.0) {
		fresh = new_ground(p, k, grain);
		fresh.rgb *= mix(change_gain, 1.0, fresh.w);
		c = mix(c, fresh.rgb, anew.x * (1.0 - bare * 0.3));
	}
	c = mix(c, vec3(1.0, 0.92, 0.62), ill.y * 0.8);
	c *= 0.94 + 0.12 * grain;
	// Fondo del canyon e pareti: strati di pietra, larghi e stretti.
	float dry = smoothstep(0.47, 0.56, g.g + (m - 0.5) * 0.10);
	c = mix(c, dust * (0.86 + 0.24 * step(0.5, k) + 0.08 * step(0.6, streak)), dry);
	float steep = step(n.y + (m - 0.5) * 0.12, 0.80);
	float bend = wp.y + (vnoise(wp.xz * 0.02) - 0.5) * 9.0 + (vnoise(wp.xz * 0.11) - 0.5) * 2.2;
	float layer = vnoise(vec2(floor(bend * 0.36) * 7.3, 3.0));
	vec3 stone = layer < 0.36 ? band_a : (layer < 0.68 ? band_b : band_c);
	stone *= 0.88 + 0.2 * step(0.5, vnoise(vec2((wp.x + wp.z) * 0.22, bend * 0.5)));
	stone *= fract(bend * 0.36) < 0.13 ? 0.76 : 1.0;
	// Vicino al mare e fra le due regioni la pietra è grigia, col muschio.
	float grey = smoothstep(0.52, 0.40, g.g) * clamp(where_.r + where_.g + 0.25, 0.0, 1.0);
	float slab = vnoise(vec2(floor(bend * 0.55) * 3.7, 11.0));
	vec3 rough = cliff * (0.80 + 0.22 * slab + 0.10 * step(0.55, vnoise(vec2((wp.x - wp.z) * 0.30, wp.y * 0.16))));
	rough *= fract(bend * 0.55) < 0.10 ? 0.82 : 1.0;
	rough = mix(rough, mix(low, high, 0.35), smoothstep(0.68, 0.74, n.y + (m - 0.5) * 0.12));
	stone = mix(stone, rough, grey);
	c = mix(c, stone, steep * (1.0 - bare));
	c *= 1.0 - 0.6 * smoothstep(0.35, 0.65, g.b + (m - 0.5) * 0.5);
	// La riva: sabbia chiara dove la terra tocca l'acqua.
	c = mix(c, vec3(0.80, 0.72, 0.54), smoothstep(sea_level + 5.0, sea_level + 1.5, wp.y + (m - 0.5) * 3.0));
	// Le pozze, coi disegni della brughiera.
	if (away < 130.0) {
		for (int i = 0; i < 9; i++) {
			if (pools[i].z <= 0.0) { continue; }
			float d = distance(p, pools[i].xy) + (vnoise(p * 1.2) - 0.5) * 0.7;
			if (d > pools[i].z + 0.8) { continue; }
			float mud = clamp(pools[i].w, 0.0, 1.0);
			float dried = clamp(pools[i].w - 1.0, 0.0, 1.0);
			float boil = clamp(-pools[i].w, 0.0, 1.0);
			float ring = sin(d * 3.2 - clock * (2.4 + 9.0 * step(0.01, boil))) * 0.5 + 0.5;
			vec3 water = mix(mix(pool_deep, mud_deep, mud), mix(pool_light, mud_light, mud), step(0.86, ring) * 0.55 + smoothstep(pools[i].z * 0.55, pools[i].z, d) * 0.5);
			vec2 nest = floor(p / 1.3);
			float swell = fract(h21(nest) + clock * 0.35);
			float bubble = distance(p, (nest + 0.3 + 0.4 * vec2(h21(nest + 3.0), h21(nest + 5.0))) * 1.3) - swell * 0.5;
			water = mix(water, mud_light * 1.25, mud * step(abs(bubble), 0.09) * step(swell, 0.85));
			water = mix(water, vec3(0.92, 1.0, 1.0), step(1.0 - boil * 0.32, h21(floor(p * 3.5) + floor(clock * 7.0))) * step(0.01, boil));
			vec2 plate = p * 0.9 + vec2(vnoise(p * 1.3), vnoise(p * 1.3 + 8.0)) * 0.9;
			float split = min(abs(fract(plate.x) - 0.5), abs(fract(plate.y + floor(plate.x + 0.5) * 0.5) - 0.5));
			water = mix(water, mix(mud_deep * 0.6, path_color, step(0.07, split)), dried);
			c = mix(c, water, step(d, pools[i].z));
			c = mix(c, mix(path_color * 1.2, mud_deep * 0.7, mud), smoothstep(0.35, 0.2, abs(d - pools[i].z - 0.2)));
		}
	}
	// Il sole: gradini netti; sotto le chiome macchie di luce.
	float slant = dot(n, sun_way);
	float sun = light.r * smoothstep(0.30, 0.38, slant + (m - 0.5) * 0.10);
	float under = light.b + (vnoise(p * 0.75 + 3.0) - 0.5) * 0.75;
	sun *= 1.0 - 0.92 * smoothstep(0.42, 0.50, under);
	float shine = max(fresh.w * anew.x, strange.w * (1.0 - anew.x) * (1.0 - bare * step(burn.x, 0.0)));
	c = mix(lit_by(c, sun) * mix(0.62, 1.0, light.g) * (0.92 + 0.2 * smoothstep(0.55, 0.9, slant)), c * 1.05, shine);
	c += arena_glow * anew.y * 0.8;
	ALBEDO = aired(c, wp, CAMERA_POSITION_WORLD);
}
