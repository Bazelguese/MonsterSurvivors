shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/moor.gdshaderinc"
#include "res://shaders/parted.gdshaderinc"
// Le piante: riquadri girati come la camera. Dati di ognuna (INSTANCE_CUSTOM):
// casella del foglio, grandezza, specchiata, tinta. Gli stessi riquadri si
// ripetono su tutta la mappa: qui si tolgono da sentieri e prati battuti e si
// diradano a macchie, così la ripetizione non si vede.
uniform sampler2D sheet : filter_linear_mipmap;
uniform vec2 sheet_cells = vec2(4.0, 2.0);
uniform vec3 cam_right = vec3(1, 0, 0);
uniform vec3 cam_up = vec3(0, 1, 0);
uniform vec2 walker = vec2(0.0);
uniform float wind = 0.16;
// 1 = piante sparse (si diradano), 0 = messe a mano (stendardi, Quercia).
uniform float scattered = 1.0;
// Quanto è carica (la Quercia prima del fulmine): scariche chiare sui rami.
uniform float lit = 0.0;
uniform vec3 leaf_low : source_color;
uniform vec3 leaf_high : source_color;
uniform vec3 flower : source_color;
uniform vec3 free_low : source_color;
uniform vec3 free_high : source_color;
uniform vec3 free_flower : source_color;
uniform vec3 cloth : source_color = vec3(0.42, 0.07, 0.20);
uniform vec3 ink : source_color = vec3(0.05, 0.04, 0.07);
varying vec2 suv;
varying vec2 feet;
varying float tint;
varying float kind;
// Il quarto che cambia: quanto, e il fuoco (quanto brucia, quanto è nero).
varying float other;
varying vec2 burn;

void vertex() {
	feet = MODEL_MATRIX[3].xz;
	kind = INSTANCE_CUSTOM.x;
	tint = INSTANCE_CUSTOM.w;
	float size = INSTANCE_CUSTOM.y;
	bool banner = scattered < 0.5 && kind > 5.5 && kind < 6.5;
	if (banner) { size *= 1.0 - freed(feet).x; }
	other = scattered > 0.5 ? quarter_at(feet) * (1.0 - freed(feet).x) : 0.0;
	burn = vec2(0.0);
	if (scattered > 0.5) {
		vec2 worn = trodden(feet);
		float thick = vnoise(feet * 0.075 + 40.0) * 1.7 - 0.18;
		if (worn.x < 0.4 || worn.y < -0.5 || fract(tint * 7.13) > thick || max(abs(feet.x), abs(feet.y)) > half_side) { size = 0.0; }
		if (other > 0.5) {
			if (quarter_kind == 0) { size *= 1.12; }
			if (quarter_kind == 1) {
				vec3 fire = flames(feet);
				burn = fire.xz;
				size *= burn.x > 0.0 ? 1.15 + 0.35 * sin(clock * 9.0 + tint * 40.0) * burn.x + 0.55 * burn.x : 1.0 - 0.5 * burn.y;
			}
			if (quarter_kind == 2 && fract(tint * 13.7) > 0.72) { size = 0.0; }
		}
	}
	size *= parted_at(feet);
	vec2 q = vec2(UV.x - 0.5, 1.0 - UV.y);
	float wave = sin(clock * 2.1 - feet.x * 0.35 - feet.y * 0.2) * 0.7 + sin(clock * 4.3 + feet.x * 0.9) * 0.3;
	vec2 away = feet - walker;
	float push = scattered * smoothstep(1.7, 0.2, length(away));
	vec3 bend = cam_right * wave * wind + vec3(away.x, 0.0, away.y) / max(length(away), 0.1) * push * 0.7;
	float stiff = kind > 5.5 || scattered < 0.5 ? 0.12 : 1.0;
	VERTEX = vec3(feet.x, ground_at(feet) - 0.03 - (scattered < 0.5 ? sunken(feet) : 0.0), feet.y) + (cam_right * q.x + cam_up * q.y * (1.0 - push * 0.35 * stiff)) * size + bend * q.y * q.y * size * stiff;
	float u = INSTANCE_CUSTOM.z > 0.5 ? 1.0 - UV.x : UV.x;
	suv = (vec2(mod(kind, sheet_cells.x), floor(kind / sheet_cells.x)) + vec2(u, UV.y)) / sheet_cells;
}

void fragment() {
	vec4 s = texture(sheet, suv);
	vec2 f = freed(feet);
	vec3 low = mix(leaf_low, free_low, f.x);
	vec3 high = mix(leaf_high, free_high, f.x);
	vec3 leaf = mix(low, high, clamp((s.r - 0.4) / 0.6, 0.0, 1.0)) * (0.85 + 0.3 * tint);
	// Solo le piante sparse hanno i colori dell'ora: canne e alberi hanno i loro.
	if (scattered < 0.5) { leaf *= mix(day_tint, vec3(1.0), f.x); }
	vec2 g = changed(feet) * (1.0 - f.x);
	leaf = mix(leaf, mix(quarter_leaf_low, quarter_leaf_high, clamp((s.r - 0.4) / 0.6, 0.0, 1.0)) * (0.85 + 0.3 * tint) * day_tint, other);
	leaf = mix(leaf, mix(arena_dark, arena_light * 1.15, clamp((s.r - 0.4) / 0.6, 0.0, 1.0)) * (0.85 + 0.3 * tint) * day_tint, g.x * 0.9);
	vec3 bud = mix(flower, free_flower, f.x) * (0.45 + 0.6 * s.r);
	bud = mix(bud, quarter_glow * (0.45 + 0.6 * s.r) * (quarter_kind == 2 ? 0.6 : 1.0), other);
	bud = mix(bud, arena_glow * (0.4 + 0.6 * s.r), g.x);
	vec3 c = mix(leaf, bud, step(0.5, s.g));
	if (scattered < 0.5 && kind > 5.5 && kind < 6.5) { c = mix(vec3(0.16, 0.12, 0.13), cloth, step(0.5, s.g)) * (0.5 + 0.7 * s.r); }
	c = mix(c, vec3(0.1, 0.085, 0.08) * (0.6 + 0.9 * s.r), burn.y * 0.9);
	if (burn.x > 0.0) {
		// La pianta che brucia è una fiamma: chiara in basso, rossa in punta.
		float up = 1.0 - fract(suv.y * sheet_cells.y) + (vnoise(vec2(suv.x * 60.0, suv.y * 40.0 + clock * 5.0)) - 0.5) * 0.35;
		c = mix(vec3(1.0, 0.88, 0.42), quarter_glow, smoothstep(0.08, 0.2, up));
		c = mix(c, vec3(0.8, 0.16, 0.04), smoothstep(0.34, 0.46, up));
	}
	c = mix(burn.x > 0.0 ? vec3(0.42, 0.06, 0.02) : ink, c, smoothstep(0.15, 0.32, s.r));
	c *= burn.x > 0.0 ? 1.12 : sky_light(feet, f.x);
	c += (free_flower * 0.6 + 0.2) * f.y * 0.8;
	c += arena_glow * g.y * 0.8;
	c += flower * lit * (0.35 + 1.1 * step(0.55, vnoise(suv * vec2(16.0, 26.0) + floor(clock * 14.0) * 3.7)));
	ALBEDO = aired(c, length(VERTEX), feet);
	ALPHA = s.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
