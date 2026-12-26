shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, depth_draw_never, cull_disabled;
#include "res://shaders/map_common.gdshaderinc"
// Il torrente: tinte piatte e segni netti, come il terreno. Dove è alto è un nastro
// scuro e pieno, con le strisce della corrente che corrono verso valle: non si
// passa. Ai guadi è un velo che lascia vedere la ghiaia, coi cerchi attorno ai
// sassi: si passa. Fra l'uno e l'altro c'è una riga di schiuma. Dove il terreno
// cade, cade anche lui.
// Si muove solo con water_clock, che MapTerrain porta avanti col tempo del gioco
// e fa ripartire da zero dopo `period` secondi: qui ogni movimento si ripete un
// numero intero di volte in un periodo, così il ritorno non si vede.

// --- La mappa (li mette MapTerrain) ---
uniform sampler2D relief_map : filter_linear, repeat_disable;  // blu = quota
uniform vec4 map_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec2 fords[4];  // i centri dei guadi, e quanti sono
uniform int ford_count = 0;
uniform float ford_radius = 0.0;
uniform float ford_ramp = 1.0;
uniform float water_depth = 1.0;  // quanta acqua c'è al centro: di solito e ai guadi
uniform float ford_water_depth = 0.1;
uniform float water_clock = 0.0;

// --- L'atmosfera ---
uniform vec3 water_color : source_color = vec3(0.2, 0.4, 0.5);
uniform vec3 deep_color : source_color = vec3(0.1, 0.2, 0.3);
uniform vec3 foam_color : source_color = vec3(0.7);
uniform vec3 fog_color : source_color = vec3(0.2);
uniform float fog_density = 0.0;

// --- L'aspetto (numeri nel materiale dell'acqua, data/maps/) ---
// Dopo quanti secondi di gioco il disegno si ripete uguale.
uniform float period = 120.0;
// L'acqua si disegna come se fosse più vicina alla camera di questo tanto (unità):
// così il filo della riva è la curva liscia calcolata qui, non lo spigolo dei
// triangoli del terreno.
uniform float shore_lift = 0.2;

group_uniforms riva;
// Il filo: da che livello c'è acqua (0 = asciutto, 1 = profonda come al centro),
// quanto è irregolare, e ogni quante unità.
uniform float shore_from = 0.04;
uniform float shore_wobble = 0.14;
uniform float shore_wobble_length = 1.7;
// La riga chiara lungo il filo: larghezza (unità), e quanto respira (0-1), con onde
// lunghe lap_length che scendono la corrente ogni lap_seconds.
uniform float shore_line = 0.05;
uniform float lap = 0.45;
uniform float lap_length = 3.1;
uniform float lap_seconds = 2.4;

group_uniforms fondo;
// La vena scura: mezza larghezza (unità) e quanto serpeggiano i suoi bordi; ogni
// quante unità, e l'onda che li percorre.
uniform float core_width = 1.05;
uniform float core_wobble = 0.55;
uniform float core_wobble_length = 3.6;
uniform float core_wave = 0.07;
uniform float core_wave_length = 2.3;
uniform float core_wave_seconds = 1.5;
uniform float core_round = 0.6;  // quanto è tonda la sua punta, verso i guadi
// Quanto copre l'acqua alta e quanto quella bassa (0-1).
uniform float deep_cover = 0.97;
uniform float ford_cover = 0.34;

group_uniforms corrente;
// Le strisce: corrono a flow_speed (unità al secondo), nascono, si allungano e
// spariscono in streak_life secondi. Una ogni casella (lunga, larga), se il caso lo vuole.
uniform float flow_speed = 1.9;
uniform float streak_life = 2.4;
uniform vec2 streak_cell = vec2(5.5, 0.42);
uniform float streak_share = 0.5;
uniform float streak_length = 2.0;
uniform float streak_width = 0.05;
uniform float streak_bend = 0.12;  // quanto seguono una linea che ondeggia
uniform float streak_shore = 0.45;  // non arrivano alla riva: solo da questo livello in su
uniform float ford_streak = 0.6;  // ai guadi sono più sottili (0-1)
uniform float band_width = 0.15;  // le strisce larghe, del colore di mezzo, sulla vena scura

group_uniforms guado;
// La schiuma sul ciglio fra guado e acqua alta: larghezza e quanto è frastagliata.
uniform float lip_width = 0.1;
uniform float lip_wobble = 0.3;
uniform float lip_wobble_length = 1.1;
uniform float lip_gap = 0.3;  // la seconda riga, spezzata: quanto più in là
// I segni attorno ai sassi della ghiaia (gli stessi del terreno): da che raggio in su
// un sasso li ha; una riga a U che lo abbraccia a ring_gap, aperta a valle, e
// un'altra che se ne stacca fino a ring_reach in ring_seconds. Larghezza della riga, e
// quanto è chiara (0 = come l'acqua, 1 = come la schiuma). A valle si allungano
// wake_stretch volte e finiscono in wake_length unità.
uniform float gravel_cell = 0.5;
uniform float gravel_share = 0.6;
uniform float gravel_size = 0.09;
uniform float ring_from = 0.07;
uniform float ring_gap = 0.03;
uniform float ring_reach = 0.13;
uniform float ring_seconds = 1.6;
uniform float ring_line = 0.03;
uniform float ring_tone = 0.55;
uniform float wake_length = 0.5;
uniform float wake_stretch = 3.0;

group_uniforms cascata;
// Prima del ciglio, in fall_loosen unità, l'acqua smette di seguire la riva: diventa
// un getto largo fall_half_width per parte, e si disegna più vicina alla camera di
// fall_lift, perché la roccia dietro non la buchi. La vena scura finisce prima.
uniform float fall_loosen = 2.0;
uniform float fall_half_width = 1.8;
uniform float fall_lift = 1.2;
uniform float fall_core_gap = 0.7;
// Le sue strisce, come quelle della corrente ma fitte e veloci.
uniform float fall_speed = 5.0;
uniform float fall_life = 0.8;
uniform vec2 fall_cell = vec2(5.5, 0.22);
uniform float fall_share = 0.85;
uniform float fall_length = 2.4;
uniform float fall_width = 0.09;
uniform float froth_wobble = 0.3;  // quanto ribolle il bordo della schiuma al piede (0-1)

group_uniforms foschia;
uniform float fog_start = 26.0;
uniform float fog_top = -3.0;
uniform float fog_depth_gain = 12.0;

varying vec3 world_position;
varying vec2 flow;  // verso valle, sul piano
varying float steep;  // 0 = scorre, 1 = cade
varying float froth;  // 1 = al piede di una cascata
varying float past_edge;  // quanto si è oltre il ciglio dove il torrente lascia il campo
varying float loose;  // 0 = fra le rive, 1 = getto libero

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	flow = NORMAL.xz;
	steep = COLOR.r;
	froth = COLOR.g;
	past_edge = UV2.x;
	loose = smoothstep(-fall_loosen, 0.0, past_edge);
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 lifted = PROJECTION_MATRIX * vec4(view.xyz * (1.0 - mix(shore_lift, fall_lift, loose) / length(view.xyz)), 1.0);
	POSITION = PROJECTION_MATRIX * view;
	POSITION.z = lifted.z / lifted.w * POSITION.w;
}

// Quante volte un movimento lungo circa `seconds` sta nel periodo: un numero intero.
float laps(float seconds) {
	return max(floor(period / seconds + 0.5), 1.0);
}

// Un'onda fra -1 e 1 che scende la corrente.
float wave(float along, float length_units, float seconds, float shift) {
	return sin(6.2831853 * (along / length_units - water_clock / period * laps(seconds) + shift));
}

// Le pennellate della corrente. `p` = (lungo la corrente, di traverso) in unità. In ogni
// casella larga `cell` ne vive una alla volta: nasce sottile, corre e si allunga,
// si assottiglia e sparisce, poi ne nasce un'altra altrove. Restituisce quanto il
// pixel è coperto.
float strokes(vec2 p, vec2 cell, float share, float speed, float life, float reach, float width,
		float bend, float seed, float pixel) {
	float lives = laps(life);
	float lane = floor(p.y / cell.y);
	float home = floor(p.x / cell.x);
	float found = 0.0;
	// Chi nasce in una casella può arrivare in quella a valle, non oltre: per questo
	// nasce abbastanza indietro (se no sparirebbe di colpo).
	float room = max(2.0 * cell.x - speed * life - reach, 0.0);
	for (int back = 0; back <= 1; back++) {
		vec2 square = vec2(home - float(back), lane);
		float turn = water_clock / period * lives + hash2(square + seed);
		float age = fract(turn);
		float born = mod(floor(turn), lives);
		vec2 dice = square + seed + born * vec2(1.7, 3.1);
		if (hash2(dice + 4.7) > share) {
			continue;
		}
		float growth = 1.0 - (1.0 - age) * (1.0 - age);
		float size = reach * mix(0.5, 1.0, hash2(dice + 8.3)) * mix(0.25, 1.0, growth);
		float tail = square.x * cell.x + hash2(dice + 1.9) * room + age * speed * life;
		float t = (p.x - tail) / size;
		if (t <= 0.0 || t >= 1.0) {
			continue;
		}
		float middle = (lane + 0.35 + 0.3 * hash2(dice + 6.1)) * cell.y
				+ bend * sin(p.x * 1.1 + 6.28 * hash2(square + seed + 2.7));
		// A goccia: la testa più piena della coda.
		float belly = sin(3.14159 * pow(t, 1.4)) * sin(3.14159 * age);
		found = max(found, ink(abs(p.y - middle) / pixel, width * belly / pixel));
	}
	return found;
}

// I cerchi attorno ai sassi e la loro scia: quanto il pixel ne è coperto.
float stone_ripples(vec2 p, vec2 downstream, float pixel) {
	vec2 home = floor(p / gravel_cell);
	float found = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 square = home + vec2(float(i), float(j));
			vec4 stone = stone_at(square, gravel_cell, gravel_share, gravel_size);
			if (stone.w < 0.5 || stone.z < ring_from) {
				continue;
			}
			vec2 from = p - stone.xy;
			float along = dot(from, downstream);
			float side = from.x * downstream.y - from.y * downstream.x;
			// A valle la distanza si accorcia: il cerchio diventa una U lunga.
			float away = length(vec2(side, along > 0.0 ? along / wake_stretch : along));
			float line = ring_line * (1.0 - smoothstep(0.0, wake_length, along));
			float age = fract(water_clock / period * laps(ring_seconds) + hash2(square + 21.3));
			float hug = ink(abs(away - stone.z - ring_gap) / pixel, line / pixel);
			float ring = ink(abs(away - stone.z - ring_gap - ring_reach * age) / pixel,
					line * (1.0 - age) * smoothstep(0.0, 0.25, age) / pixel);
			found = max(found, max(hug, ring));
		}
	}
	return found;
}

void fragment() {
	vec2 spot = world_position.xz;
	float ground = smooth_sample(relief_map, (spot - map_rect.xy) / map_rect.zw).b;
	float along = UV.x;
	float side = UV.y;
	float pixel = max(length(fwidth(world_position)) * 0.7, 1e-5);

	// Quanto si è oltre il cerchio del guado più vicino (negativo: dentro).
	float beyond = 1e3;
	for (int i = 0; i < ford_count; i++) {
		beyond = min(beyond, distance(spot, fords[i]) - ford_radius);
	}
	float full = mix(ford_water_depth, water_depth, smoothstep(0.0, ford_ramp, beyond));

	// Il filo dell'acqua. Il getto che cade non tocca le rive: lì conta solo quanto
	// si è lontani dal mezzo.
	float ragged = soft_noise(spot / shore_wobble_length + 13.7) - 0.5;
	float level = mix((world_position.y - ground) / full,
			(fall_half_width - abs(side)) / max(fall_half_width - core_width, 1e-4), loose);
	float shore = level - shore_from - shore_wobble * ragged;
	float inside = cut(0.0, shore);
	float breath = 1.0 + lap * wave(along, lap_length, lap_seconds, ragged);
	float foam = ink(abs(shore) / max(fwidth(shore), 1e-6), 2.0 * shore_line * breath / pixel);

	// Il ciglio del guado: alto o basso, con un taglio frastagliato che ribolle.
	float lip = beyond + lip_wobble * (soft_noise(spot / lip_wobble_length + 5.1) - 0.5)
			+ 0.25 * lip_wobble * wave(side, lip_wobble_length, lap_seconds, ragged);
	float is_deep = cut(0.0, lip);
	float lip_pixel = max(fwidth(lip), 1e-6);
	foam = max(foam, ink(abs(lip) / lip_pixel, lip_width * breath / pixel));
	foam = max(foam, ink(abs(lip - lip_gap) / lip_pixel, 0.5 * lip_width / pixel)
			* cut(0.5, soft_noise(vec2(side * 1.7, beyond) + 40.0)));

	// La vena scura in mezzo, che finisce tonda prima del ciglio.
	float reach = core_width + core_wobble * (soft_noise(vec2(along / core_wobble_length, sign(side) * 7.0)) - 0.5)
			+ core_wave * wave(along, core_wave_length, core_wave_seconds, 0.3 * sign(side));
	vec2 margin = core_round - vec2(reach - abs(side), min(lip - 2.0 * lip_gap, -past_edge - fall_core_gap));
	float core = cut(0.0, core_round - length(max(margin, 0.0)));

	// La corrente.
	vec2 stream = vec2(along, side);
	float streaks = strokes(stream, streak_cell, streak_share, flow_speed, streak_life, streak_length,
			streak_width * mix(ford_streak, 1.0, is_deep), streak_bend, 0.0, pixel)
			* (1.0 - steep) * cut(streak_shore, level);
	float bands = strokes(stream + vec2(2.3, 0.2), streak_cell * vec2(1.0, 1.5), streak_share, flow_speed,
			streak_life, streak_length * 1.3, band_width, streak_bend, 50.0, pixel);
	float ripples = stone_ripples(spot, normalize(flow), pixel);
	// La cascata: strisce fitte e veloci, chiare e scure, e la schiuma dove batte.
	foam = max(foam, strokes(stream, fall_cell, fall_share, fall_speed, fall_life,
			fall_length, fall_width * steep, 0.02, 90.0, pixel));
	core = max(core, strokes(stream + 0.5 * fall_cell, fall_cell, fall_share, fall_speed,
			fall_life, fall_length, fall_width * steep, 0.02, 170.0, pixel));
	float churn = wave(side, 0.9, 1.1, 0.0) + wave(-side, 0.53, 0.8, 0.4);
	foam = max(foam, cut(0.5, froth * (1.0 + froth_wobble * churn)));
	// Il filo dove si piega e comincia a cadere, spezzato.
	float bend = past_edge + 0.5 * lip_wobble * (ragged + 0.3 * churn);
	foam = max(foam, ink(abs(bend) / max(fwidth(bend), 1e-6), 0.7 * lip_width * breath / pixel)
			* cut(0.42, soft_noise(vec2(side * 1.3 + 7.0, 3.0))));
	foam = max(foam, max(streaks, ring_tone * ripples * (1.0 - is_deep)));

	vec3 color = mix(water_color, deep_color, core * (1.0 - bands));
	color = mix(color, foam_color, foam);
	float cover = max(mix(ford_cover, deep_cover, is_deep), foam);

	float clear = fog_clear(fog_density, length(VERTEX), fog_start, world_position.y, fog_top,
			fog_depth_gain);
	ALBEDO = mix(fog_color, color, clear);
	ALPHA = inside * cover;
}
