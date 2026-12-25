shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://shaders/moor.gdshaderinc"
uniform float highest = 1.0;
uniform vec3 soil : source_color;
uniform vec3 grass_low : source_color;
uniform vec3 grass_high : source_color;
uniform vec3 path_color : source_color;
uniform vec3 free_low : source_color;
uniform vec3 free_high : source_color;
uniform vec3 free_bloom : source_color;
// Le pozze: x, z, raggio, e com'è: 0 acqua, sotto zero acqua che bolle, 1 fango, 2 fango secco.
uniform vec4 pools[9];
uniform vec3 pool_deep : source_color;
uniform vec3 pool_light : source_color;
uniform vec3 mud_deep : source_color;
uniform vec3 mud_light : source_color;
// Com'è fatta la terra dell'arena cambiata (ZonesGroundData.Pattern): 0 braci, 1 rovi sani, 2 macerie, 3 schegge.
uniform int arena_pattern = 0;
// Fin dove è arrivata la scossa (0 = nessuna); da che parte guarda l'occhio e mezza larghezza (0 = non c'è).
uniform float arena_shock = 0.0;
uniform vec2 arena_gaze = vec2(0.0);
varying vec3 wp;
varying float sun;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = wp.xz;
	float e = 0.5;
	float here = ground_at(p);
	VERTEX.y += here;
	wp.y += here;
	vec2 s = vec2(ground_at(p + vec2(e, 0)) - ground_at(p - vec2(e, 0)), ground_at(p + vec2(0, e)) - ground_at(p - vec2(0, e))) / (2.0 * e);
	sun = clamp(1.0 + dot(s, normalize(vec2(1.0, 0.6))) * 1.5, 0.5, 1.6);
}

// Quanto manca all'orlo della pietra più vicina, e un numero suo.
vec2 pebbles(vec2 p) {
	vec2 cell = floor(p);
	float first = 9.0;
	float second = 9.0;
	float who = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 near = cell + vec2(float(x), float(y));
			float d = distance(p, near + 0.15 + 0.7 * vec2(h21(near + 0.5), h21(near + 7.5)));
			if (d < first) { second = first; first = d; who = h21(near + 3.5); } else { second = min(second, d); }
		}
	}
	return vec2(second - first, who);
}
// La terra nuova: colore, e in w quanto brilla da sola (non la scurisce la nuvola).
vec4 new_ground(vec2 p, float k, float grain) {
	vec3 c = mix(arena_dark, arena_light, smoothstep(0.36, 0.4, k) * 0.45 + smoothstep(0.52, 0.55, k) * 0.45);
	if (arena_pattern == 0) {
		// Crepe di brace che respirano, e qualche tizzone.
		float vein = abs(vnoise(p * 0.75 + vec2(vnoise(p * 1.7), vnoise(p * 1.7 + 4.0)) * 0.8) - 0.5);
		float heat = 0.55 + 0.45 * sin(clock * 1.7 + vnoise(p * 0.35) * 14.0);
		float hot = smoothstep(0.05, 0.02, vein) * step(0.45, vnoise(p * 0.3 + 30.0));
		hot = max(hot, step(0.985, grain) * step(0.4, heat));
		return vec4(mix(mix(c, arena_dark * 0.5, smoothstep(0.12, 0.05, vein)), arena_glow * (0.6 + 0.7 * heat), hot), hot);
	}
	if (arena_pattern == 1) {
		// Tralci che si intrecciano, con le foglie chiare.
		float stem = min(abs(vnoise(p * 0.55 + 12.0) - 0.5), abs(vnoise(p * vec2(0.8, 0.5) + 50.0) - 0.5));
		c = mix(c, arena_dark * 0.75, smoothstep(0.045, 0.03, stem));
		c = mix(c, arena_glow * 0.85, smoothstep(0.022, 0.012, stem) * 0.6);
		return vec4(mix(c, arena_glow, step(0.965, grain) * smoothstep(0.12, 0.05, stem)), 0.0);
	}
	if (arena_pattern == 2) {
		// Pietre spaccate di ogni misura.
		vec2 stone = pebbles(p * 0.95);
		vec2 grit = pebbles(p * 2.6 + 9.0);
		c = mix(c, arena_light * (0.62 + 0.55 * stone.y), step(0.35, stone.y) * step(0.12, stone.x));
		c = mix(c, arena_light * (0.7 + 0.5 * grit.y), step(0.72, grit.y) * step(0.2, grit.x));
		return vec4(mix(c, arena_dark * 0.7, step(0.35, stone.y) * step(stone.x, 0.1)), 0.0);
	}
	if (arena_pattern == 4) {
		// Acqua bassa e pulita: sassi sul fondo, una rete di luce che si muove, orli chiari.
		vec2 stone = pebbles(p * 0.8);
		c = mix(c, arena_light * (0.7 + 0.4 * stone.y), step(0.55, stone.y) * step(0.14, stone.x) * 0.6);
		vec2 flow = p + vec2(clock * 0.25, sin(clock * 0.5 + p.x * 0.4) * 0.3);
		float net = min(abs(vnoise(flow * 0.9) - 0.5), abs(vnoise(flow * 1.3 + vec2(40.0, -clock * 0.3)) - 0.5));
		c = mix(c, arena_glow * 0.75, smoothstep(0.045, 0.02, net) * 0.55);
		float spark = step(0.988, h21(floor(p * 4.0) + floor(clock * 1.6)));
		return vec4(mix(c, arena_glow, spark), 0.0);
	}
	if (arena_pattern == 5) {
		// Erba pettinata dal vento: strisce chiare che corrono, e raffiche larghe.
		float comb = vnoise(vec2(p.x * 0.35 - clock * 1.1, p.y * 3.2 + vnoise(p * 0.4) * 2.2));
		float gust = smoothstep(0.52, 0.72, vnoise(vec2(p.x * 0.09 - clock * 0.55, p.y * 0.16)));
		c = mix(c, arena_light * 1.12, step(0.6, comb) * (0.35 + 0.5 * gust));
		c = mix(c, arena_glow * 0.92, step(0.76, comb) * gust);
		return vec4(c, 0.0);
	}
	if (arena_pattern == 6) {
		// Terra nera corsa da vene accese; la scossa è un anello frastagliato che corre.
		float vein = abs(vnoise(p * 0.6 + vec2(vnoise(p * 2.0), vnoise(p * 2.0 + 8.0)) * 0.9) - 0.5);
		float beat = step(0.45, vnoise(p * 0.25 + floor(clock * 5.0) * 3.1));
		float on = smoothstep(0.035, 0.015, vein) * (0.35 + 0.65 * beat);
		float far = distance(p, arena_wave.xy) + (vnoise(vec2(atan(p.y - arena_wave.y, p.x - arena_wave.x) * 9.0, floor(clock * 14.0))) - 0.5) * 1.7;
		float ring = arena_shock > 0.0 ? smoothstep(0.75, 0.4, abs(far - arena_shock)) : 0.0;
		float tail = arena_shock > 0.0 ? smoothstep(-6.0, 0.0, far - arena_shock) * step(far, arena_shock) : 0.0;
		on = max(on, smoothstep(0.09, 0.05, vein) * tail);
		c = mix(c, arena_glow * 0.85, on * 0.8);
		return vec4(mix(c, mix(arena_glow, vec3(1.0), 0.55), ring), max(ring, on * 0.7));
	}
	if (arena_pattern == 7) {
		// Cerchi attorno all'occhio, e lo spicchio di luce di dove guarda.
		vec2 out_way = p - arena_wave.xy;
		float far = length(out_way);
		float rune = abs(fract(far / 3.4 + (vnoise(p * 0.5) - 0.5) * 0.22) - 0.5);
		c = mix(c, arena_dark * 0.6, smoothstep(0.1, 0.05, rune) * 0.7);
		if (arena_gaze.y > 0.0) {
			float off = abs(mod(atan(out_way.y, out_way.x) - arena_gaze.x + 3.14159, 6.28318) - 3.14159) - arena_gaze.y;
			float inside = smoothstep(0.02, -0.02, off) * smoothstep(1.0, 2.5, far);
			float rim = smoothstep(0.35, 0.12, abs(off) * far) * step(2.5, far);
			c = mix(c, arena_glow, inside * (0.34 + 0.12 * step(0.5, fract(far * 0.5 - clock * 1.6))));
			return vec4(mix(c, arena_glow * 1.1, rim), max(inside * 0.6, rim));
		}
		return vec4(c, 0.0);
	}
	// Schegge appuntite che luccicano a turno.
	vec2 q = p * 1.25;
	vec2 cell = floor(q);
	vec2 in_cell = fract(q) - 0.5;
	float turn = h21(cell + 2.0) * 6.283;
	in_cell = vec2(in_cell.x * cos(turn) + in_cell.y * sin(turn), in_cell.y * cos(turn) - in_cell.x * sin(turn));
	float blade = step(abs(in_cell.y), (0.42 - in_cell.x) * 0.24) * step(-0.36, in_cell.x) * step(0.45, h21(cell + 5.0));
	float glint = step(0.93, sin(clock * 1.3 + h21(cell) * 40.0));
	c = mix(c, mix(arena_light * 1.25, arena_glow, step(0.0, in_cell.y) * 0.6), blade);
	return vec4(mix(c, vec3(1.0), blade * glint * 0.8), blade * glint);
}

// La terra del quarto che cambia: in w quanto brilla da sola.
vec4 quarter_ground(vec2 p, float k, float grain, float streak, vec3 burn) {
	vec3 c = mix(quarter_soil, quarter_low, smoothstep(0.33, 0.37, k));
	c = mix(c, mix(quarter_low, quarter_high, 0.5), smoothstep(0.46, 0.48, k));
	c = mix(c, quarter_high, smoothstep(0.57, 0.59, k) * 0.85);
	if (quarter_kind == 0) {
		// Ginestra: macchie fitte di fiorellini gialli.
		float patch_here = smoothstep(0.44, 0.56, vnoise(p * 0.22 + 17.0));
		vec2 cell = floor(p * 2.5);
		vec2 bloom = abs(p - (cell + 0.3 + 0.4 * vec2(h21(cell + 2.0), h21(cell + 5.0))) / 2.5);
		float petal = step(bloom.x + bloom.y, 0.13) * step(1.0 - 0.62 * patch_here, h21(cell + 0.3));
		return vec4(mix(c, quarter_glow * (0.7 + 0.3 * streak), petal), 0.0);
	}
	if (quarter_kind == 1) {
		// Dove è passato è nero, con qualche brace; il fronte è una riga di fiamme.
		c = mix(c, mix(quarter_soil * 1.05, quarter_soil * 1.9, smoothstep(0.46, 0.5, k)), burn.z * 0.85);
		float ember = step(0.975, grain) * step(0.35, sin(clock * 2.0 + grain * 90.0)) * burn.z;
		float side = dot(p, abs(fire_road.yx));
		float ahead = dot(p, fire_road.xy);
		float lick = vnoise(vec2(side * 1.9, ahead * 0.8 - clock * 2.2)) * 0.6 + vnoise(vec2(side * 4.6, ahead * 2.2 - clock * 4.5)) * 0.4;
		vec3 hot = mix(vec3(0.75, 0.12, 0.03), quarter_glow, smoothstep(0.36, 0.46, lick));
		hot = mix(hot, vec3(1.0, 0.86, 0.36), smoothstep(0.58, 0.64, lick) * step(0.62, burn.x));
		float on = step(0.02, burn.x) * step(0.86, lick + burn.x * 0.62);
		c = mix(c, quarter_glow, ember);
		c = mix(c, hot, on);
		c += quarter_glow * burn.y * burn.y * 0.35;
		return vec4(c, max(max(on, ember), burn.y * 0.5));
	}
	if (quarter_kind == 2) {
		// Acqua bassa fra le zolle: un orlo chiaro, righe che corrono e qualche luccichio.
		float level = 0.475 + 0.012 * sin(clock * 0.7 + p.x * 0.2);
		float water = step(k, level);
		vec3 sea = mix(vec3(0.05, 0.15, 0.2), vec3(0.12, 0.29, 0.34), smoothstep(level - 0.16, level, k));
		float line = vnoise(vec2(p.x * 0.55 + clock * 0.35, p.y * 2.3 + vnoise(p * 0.6) * 2.0));
		sea = mix(sea, quarter_glow * 0.62, step(0.71, line));
		sea = mix(sea, quarter_glow, step(0.985, h21(floor(p * 4.0) + floor(clock * 1.5))) * 0.8);
		sea = mix(sea, quarter_glow * 0.8, step(level - 0.012, k));
		return vec4(mix(c, sea, water), 0.0);
	}
	// Infestato: vene scure che pulsano, e macchie malate.
	float vein = abs(vnoise(p * 0.42 + vec2(vnoise(p * 1.1), vnoise(p * 1.1 + 6.0)) * 1.1) - 0.5);
	float beat = 0.55 + 0.45 * sin(clock * 1.5 - length(p - vec2(5.0, 10.0)) * 0.22);
	c = mix(c, quarter_soil * 0.6, smoothstep(0.075, 0.045, vein));
	float glow = smoothstep(0.03, 0.014, vein) * step(0.4, vnoise(p * 0.2 + 60.0));
	return vec4(mix(c, quarter_glow * (0.4 + 0.5 * beat), glow), glow * 0.7);
}

void fragment() {
	// Pennellate a quadretti piccoli, come i fogli degli effetti.
	vec2 p = floor(wp.xz * 10.0) / 10.0;
	float n = fbm(p * 0.16);
	float m = fbm(p * 0.9 + 20.0);
	float grain = h21(p);
	float streak = vnoise(vec2(p.x * 2.4 + p.y * 0.6, p.y * 0.9) * 1.6);
	float k = n * 0.7 + m * 0.3 + (streak - 0.5) * 0.16;
	vec2 f = freed(p);
	vec3 low = mix(grass_low, free_low, f.x);
	vec3 high = mix(grass_high, free_high, f.x);
	vec3 c = mix(soil, low, smoothstep(0.33, 0.37, k));
	c = mix(c, mix(low, high, 0.5), smoothstep(0.46, 0.48, k));
	c = mix(c, high, smoothstep(0.57, 0.59, k) * 0.85);
	c = mix(c, free_bloom, f.x * step(0.80, grain) * smoothstep(0.42, 0.52, k) * 0.7);
	// Il quarto che cambia, finché la terra non è libera.
	float other = quarter_at(p);
	vec3 burn = flames(p);
	vec4 strange = vec4(0.0);
	if (other > 0.0) {
		strange = quarter_ground(p, k, grain, streak, burn);
		strange.rgb *= mix(day_tint, vec3(1.0), strange.w);
		c = mix(c, strange.rgb, other * (1.0 - f.x));
		strange.w *= other * (1.0 - f.x);
	}
	// Sentieri e prati battuti.
	vec2 worn = trodden(p) + (m - 0.5) * 2.6;
	float bare = max(smoothstep(0.0, -0.5, worn.x), smoothstep(0.5, -0.3, worn.y));
	vec3 worn_soil = path_color * (0.88 + 0.22 * step(0.5, streak) - 0.12 * step(0.9, grain));
	if (other > 0.0 && quarter_kind == 2) { worn_soil = mix(worn_soil, mix(worn_soil * 0.62, strange.rgb, step(k, 0.43)), other * (1.0 - f.x)); }
	bare *= 1.0 - step(0.02, burn.x) * other;
	c = mix(c, worn_soil, bare * 0.9);
	strange.w *= 1.0 - bare;
	// L'arena di un ostacolo rotto; quando la roccaforte è libera il verde se la riprende.
	vec2 g = changed(p) * (1.0 - f.x);
	vec4 fresh = vec4(0.0);
	if (g.x > 0.0) {
		fresh = new_ground(p, k, grain);
		fresh.rgb *= mix(day_tint, vec3(1.0), fresh.w);
		c = mix(c, fresh.rgb, g.x * (1.0 - bare * 0.35));
	}
	c *= 0.94 + 0.12 * grain;
	c *= mix(sun * sky_light(p, f.x), 1.1, max(fresh.w * g.x, strange.w));
	c += arena_glow * g.y * 0.9;
	// Le gocce del temporale: anellini che si aprono e spariscono.
	float wet = stormy(p);
	if (wet > 0.05) {
		vec2 drop = floor(p / 1.1);
		float beat = clock * 1.6 + h21(drop) * 9.0;
		float open = fract(beat);
		float far = distance(p, (drop + 0.25 + 0.5 * vec2(h21(drop + floor(beat)), h21(drop + floor(beat) + 4.0))) * 1.1);
		c += vec3(0.13, 0.16, 0.2) * wet * step(h21(drop + floor(beat) + 9.0), 0.4) * step(abs(far - open * 0.3), 0.05) * (1.0 - open);
	}
	// Le pozze calde: orlo chiaro, fondo scuro, anelli che si allargano.
	for (int i = 0; i < 9; i++) {
		if (distance(p, pools[i].xy) > pools[i].z + 2.0) { continue; }
		float d = distance(p, pools[i].xy) + (m - 0.5) * 1.2;
		float mud = clamp(pools[i].w, 0.0, 1.0);
		float dry = clamp(pools[i].w - 1.0, 0.0, 1.0);
		float boil = clamp(-pools[i].w, 0.0, 1.0);
		float ring = sin(d * 3.2 - clock * (2.4 + 9.0 * step(0.01, boil))) * 0.5 + 0.5;
		vec3 water = mix(mix(pool_deep, mud_deep, mud), mix(pool_light, mud_light, mud), step(0.86, ring) * 0.55 + smoothstep(pools[i].z * 0.55, pools[i].z, d) * 0.5);
		// Il fango gorgoglia: bolle tonde che si gonfiano e scoppiano.
		vec2 nest = floor(p / 1.3);
		float swell = fract(h21(nest) + clock * 0.35);
		float bubble = distance(p, (nest + 0.3 + 0.4 * vec2(h21(nest + 3.0), h21(nest + 5.0))) * 1.3) - swell * 0.5;
		water = mix(water, mud_light * 1.25, mud * step(abs(bubble), 0.09) * step(swell, 0.85));
		// L'acqua che bolle: schiuma bianca, sempre più fitta.
		water = mix(water, vec3(0.92, 1.0, 1.0), step(1.0 - boil * 0.32, h21(floor(p * 3.5) + floor(clock * 7.0))) * step(0.01, boil));
		// Il fango secco: chiaro, a placche spaccate.
		vec2 slab = p * 0.9 + vec2(vnoise(p * 1.3), vnoise(p * 1.3 + 8.0)) * 0.9;
		float crack = min(abs(fract(slab.x) - 0.5), abs(fract(slab.y + floor(slab.x + 0.5) * 0.5) - 0.5));
		water = mix(water, mix(mud_deep * 0.6, path_color * 1.25, step(0.07, crack)), dry);
		c = mix(c, water * day_tint, step(d, pools[i].z));
		c = mix(c, mix(path_color * 1.7, mud_deep * 0.7, mud), smoothstep(0.35, 0.2, abs(d - pools[i].z - 0.2)));
	}
	c += (free_bloom * 0.8 + 0.25) * f.y * 0.8;
	ALBEDO = aired(c, length(VERTEX), wp.xz);
}
