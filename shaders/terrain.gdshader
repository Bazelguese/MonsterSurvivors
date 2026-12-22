shader_type spatial;
render_mode unshaded, fog_disabled;
// Il terreno della mappa: roccia a strati e sabbia, a tinte piatte in tre toni
// netti (in luce, di mezzo, in ombra) e segni a inchiostro, come i disegni dei
// mostri. Nessuna luce di Godot: il tono viene dalla direzione del sole, dalla
// luce cotta dal forno (ombre portate, angoli chiusi) e dall'atmosfera scelta.
// Tutto è calcolato sulla posizione nel mondo: la trama non si stira sulle
// pareti ripide e continua uguale su ogni forma disegnata con questo materiale.

// --- La mappa (li mette MapTerrain) ---
// Luce cotta: rosso = sole (sopra 0.5) o ombra portata; verde = angoli chiusi
// (sotto 0.5) o spigoli sporgenti (sopra); blu = fin dove l'ombra portata arriva
// in alto sopra il terreno (1 = shade_ceiling unità), per le rocce.
uniform sampler2D light_map : filter_linear, repeat_disable;
// Materiali: rosso = roccia (sopra 0.5) o sabbia; verde = bagnato (sopra 0.5);
// blu = variazione larga, che fa ondeggiare gli strati.
uniform sampler2D mask_map : filter_linear, repeat_disable;
// Il rilievo, punto per punto (lo calcola MapTerrain dalle altezze): rosso =
// salita verso est, verde = salita verso sud, blu = quota.
uniform sampler2D relief_map : filter_linear, repeat_disable;
// Il terreno nel mondo: x e z dell'angolo nord-ovest, larghezza, profondità.
uniform vec4 map_rect = vec4(0.0, 0.0, 1.0, 1.0);
// Verso il sole.
uniform vec3 sun_direction = vec3(0.0, 1.0, 0.0);
// Per le forme che non sono il terreno (le rocce): pendenza e quota sono
// quelle della forma, non quelle dell'immagine; ombra e righe sugli spigoli sono
// le loro. Le coordinate della trama di queste forme dicono cosa disegnare sul
// lato più vicino della faccia (x: 0 niente, 0.5 inchiostro, da lì a 1 una riga di
// luce sempre più larga; oltre 1 una riga larga x - 1, solo sugli spigoli al sole) e quanto dista (y, in unità della forma): le scrive il forno.
uniform bool mesh_normals = false;

// --- L'atmosfera (li mette MapTerrain a ogni cambio) ---
uniform vec3 light_color : source_color = vec3(0.5);
uniform vec3 mid_color : source_color = vec3(0.3);
uniform vec3 shade_color : source_color = vec3(0.15);
uniform vec3 rim_color : source_color = vec3(1.0);
uniform vec3 fog_color : source_color = vec3(0.2);
uniform float fog_density = 0.0;

// --- L'aspetto (numeri nel materiale della mappa, data/maps/) ---
group_uniforms toni;
// Quanto una faccia deve guardare il sole per essere in luce, e sotto quanto è
// in ombra (1 = lo guarda in pieno, 0 = di taglio). Il piano sta in mezzo.
uniform float light_from = 0.8;
uniform float shade_below = 0.74;
// Gli angoli chiusi vanno in ombra sotto questo valore del verde.
uniform float corner_shade_below = 0.3;
// La riga di luce, sul filo degli spigoli in alto: una riga larga rim_width
// (unità) dove il terreno, piegando, passa per la pendenza rim_slope (0 =
// piano, 1 = verticale). C'è solo sugli spigoli (verde sopra rim_corner_from)
// e si assottiglia fino a sparire dove lo spigolo si smussa (piena larghezza
// da rim_corner_to in su). Il sole è dietro le pareti e ne sfiora i bordi: la
// riga c'è anche dove il ripiano dietro è in ombra.
uniform float rim_slope = 0.075;
uniform float rim_width = 0.1;
uniform float rim_corner_from = 0.62;
uniform float rim_corner_to = 0.9;

group_uniforms strati;
// Gli strati seguono l'altezza nel mondo: spessore di un banco (unità; ogni
// banco ha tre strati).
uniform float strata_thickness = 1.4;
// Sulle pareti ondeggiano (di quante unità, seguendo la variazione larga);
// sul piano no, perché lì sono le curve di livello che fanno leggere i dislivelli.
uniform float strata_wobble = 1.2;
// Parete o piano: a metà fra queste due pendenze si passa di netto dai segni
// dell'uno a quelli dell'altra; fra l'una e l'altra gli strati passano piano
// dalla quota liscia del piano a quella vera della parete, senza saltare.
uniform float wall_slope_from = 0.1;
uniform float wall_slope_to = 0.3;
// Le righe a inchiostro sulle pareti: larghezza (unità), quanta parte manca
// (0-1) e ogni quante unità si interrompono; quante delle righe fra un banco e
// l'altro e di quelle dentro un banco si vedono (0-1).
uniform float line_width = 0.05;
uniform float line_break = 0.35;
uniform float line_break_length = 3.0;
uniform float bed_line_share = 0.6;
uniform float inner_line_share = 0.15;

group_uniforms roccia;
// Oltre questa pendenza è roccia comunque. La roccia scurisce i toni
// dell'atmosfera (a moltiplicare: rosso, verde, blu).
uniform float rock_slope_from = 0.12;
uniform vec3 rock_tint = vec3(0.8);
// Sulle pareti i banchi si raccolgono in fasce di uno dei tre toni (a
// moltiplicare: scuro, medio, chiaro): quanti banchi cominciano una fascia
// nuova (0-1), e quanto è più larga la riga fra due fasce.
uniform vec3 strata_tones = vec3(0.8, 0.92, 1.05);
uniform float band_share = 0.4;
uniform float band_line = 2.0;
// Quanto scuriscono le righe a inchiostro.
uniform float line_tone = 0.6;
// Le cenge: in cima a un banco su due c'è una striscia che sporge e prende un
// tono più di luce, oppure una che rientra e ne prende uno di meno. Quanti
// banchi hanno l'una e l'altra (0-1) e quanta parte del banco prende, al più.
uniform float ledge_share = 0.4;
uniform float notch_share = 0.3;
uniform float ledge_size = 0.25;
// Le giunture che spezzano i banchi in blocchi sulle pareti: ogni quante
// unità, quante ce ne sono (0-1), quanto serpeggiano (unità).
uniform float joint_spacing = 2.5;
uniform float joint_share = 0.4;
uniform float joint_wobble = 0.3;

group_uniforms rocce;
// Solo per le forme con mesh_normals. Quanto vale il blu della luce cotta, e di
// quanto un punto può stare sotto il filo dell'ombra ed essere ancora al sole
// (unità: i punti dell'immagine sono più radi degli spigoli delle rocce).
uniform float shade_ceiling = 5.0;
uniform float shade_bias = 0.1;
// Le righe sugli spigoli, luce e inchiostro: larghezza su ogni faccia (unità). La
// riga di luce è piena sugli spigoli verso il sole e si assottiglia girando, fino
// a edge_rim_least (0-1) su quelli che gli danno le spalle.
uniform float edge_rim_width = 0.07;
uniform float edge_rim_least = 0.2;
// Le righe "solo al sole" stanno sugli spigoli che lo guardano almeno così (-1, 1).
uniform float edge_sun_from = 0.25;
uniform float edge_ink_width = 0.045;
// I fianchi in ombra non sono tutti uguali: quelli che danno meno le spalle al
// sole (oltre side_from) sono più chiari, quelli che gliele danno di più (sotto
// side_dark_below) più scuri (a moltiplicare). Così si vedono le facce.
uniform float side_from = -0.35;
uniform float side_tone = 1.25;
uniform float side_dark_below = -0.5;
uniform float side_dark_tone = 0.85;
// E ogni cima ha un tono appena diverso da quelle accanto: di quanto, al più.
uniform float top_tone = 0.08;

group_uniforms piano;
// Sul piano la roccia è a gradini bassi, uno per strato: il bordo di ogni
// gradino è un nastro che prende luce se guarda il sole e fa ombra se no, e si
// assottiglia fino a sparire dove è di taglio alla luce. Quanto è largo
// (unità), quanto scurisce quello in ombra, e quanto quello in luce prende il
// colore della riga di luce dell'atmosfera (0-1). Dove il terreno è quasi piano
// (pendenza sotto step_slope_from, in unità di salita per unità) il gradino
// non c'è: lì il suo bordo non sarebbe una riga ma una macchia.
uniform float step_width = 0.35;
uniform float step_slope_from = 0.012;
uniform float step_shade = 0.72;
uniform float step_rim = 0.3;
// Più in alto più chiaro: il tono (a moltiplicare) alla quota più bassa e a
// quella più alta del campo.
uniform float floor_low = -2.2;
uniform float floor_high = 2.4;
uniform float floor_low_tone = 0.9;
uniform float floor_high_tone = 1.1;
// E ogni gradino ha un tono appena diverso dal vicino: di quanto, al più.
uniform float floor_step_tone = 0.03;
// Le crepe della roccia del piano: a chiazze. Larghezza della maglia e della
// crepa (unità), quanto scurisce, larghezza delle chiazze, da che valore del
// rumore (0-1) ci sono; di quanto serpeggiano (unità) e quanta parte manca (0-1).
uniform float crack_cell = 3.0;
uniform float crack_width = 0.035;
uniform float crack_tone = 0.8;
uniform float crack_patch = 11.0;
uniform float crack_from = 0.55;
uniform float crack_wobble = 0.5;
uniform float crack_break = 0.3;
// Il bagnato scurisce e raffredda (a moltiplicare: rosso, verde, blu).
uniform vec3 wet_tint = vec3(0.6);
// I sassolini: lato della casella in cui può essercene uno, quante caselle ne
// hanno uno (0-1), raggio (unità), quanto è più chiaro il sasso e scura l'ombra.
uniform float pebble_cell = 1.3;
uniform float pebble_share = 0.2;
uniform float pebble_size = 0.07;
uniform float pebble_light = 1.2;
uniform float pebble_shadow = 0.65;
// La ghiaia del letto del torrente: come i sassolini, ma fitta.
uniform float gravel_cell = 0.5;
uniform float gravel_share = 0.6;
uniform float gravel_size = 0.09;

group_uniforms foschia;
// Comincia a questa distanza dalla camera; nel fondo riempie tutto ciò che sta
// sotto fog_top, tanto più fitta quanto più si scende.
uniform float fog_start = 26.0;
uniform float fog_top = -3.0;
uniform float fog_depth_gain = 12.0;

varying vec3 world_position;
varying vec3 world_normal;
varying vec2 face_edge;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = vec3(0.0, 1.0, 0.0);
	face_edge = vec2(0.0);
	if (mesh_normals) {
		world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
		face_edge = vec2(UV.x, UV.y * length(MODEL_MATRIX[1].xyz));
	}
}

// Un numero a caso fra 0 e 1 per ogni numero, e per ogni casella. Senza seni:
// così esce lo stesso disegno su ogni scheda video.
float hash(float n) {
	n = fract(n * 0.1031);
	n *= n + 33.33;
	n *= n + n;
	return fract(n);
}

float hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Rumore morbido fra 0 e 1.
float soft_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(cell), hash2(cell + vec2(1.0, 0.0)), f.x),
			mix(hash2(cell + vec2(0.0, 1.0)), hash2(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// Il seme di una casella della maglia delle crepe, dentro la casella.
vec2 cell_seed(vec2 cell) {
	return vec2(hash2(cell + 5.3), hash2(cell + 9.1));
}

// Una maglia di celle irregolari: quanto dista davvero il confine più vicino
// fra due celle (in lati di casella). Sono le crepe della roccia. La distanza
// è quella vera, non una stima: una stima si allarga lontano dai semi, e la
// crepa lì diventerebbe una macchia sfumata.
float cell_edge(vec2 p) {
	vec2 home = floor(p);
	vec2 inside = p - home;
	// Prima il seme più vicino...
	vec2 near_cell = vec2(0.0);
	vec2 to_near = vec2(8.0);
	float nearest = 64.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 cell = vec2(float(i), float(j));
			vec2 to_seed = cell + cell_seed(home + cell) - inside;
			float away = dot(to_seed, to_seed);
			if (away < nearest) {
				nearest = away;
				to_near = to_seed;
				near_cell = cell;
			}
		}
	}
	// ...poi, fra i semi attorno a lui, la distanza dalla linea di mezzo più vicina.
	float edge = 8.0;
	for (int j = -2; j <= 2; j++) {
		for (int i = -2; i <= 2; i++) {
			vec2 cell = near_cell + vec2(float(i), float(j));
			vec2 to_seed = cell + cell_seed(home + cell) - inside;
			vec2 between = to_seed - to_near;
			if (dot(between, between) > 1e-5) {
				edge = min(edge, dot(0.5 * (to_near + to_seed), normalize(between)));
			}
		}
	}
	return edge;
}

// I sassi sparsi: in ogni casella larga `cell` ce n'è uno, se il caso (0-1)
// sta sotto `share`, grande al più `size`. Restituisce quanto il pixel è
// coperto dal sasso (x) e dalla sua ombra (y), che cade a destra e verso chi
// guarda come tutte le ombre. `pixel` = unità coperte da un pixel.
vec2 stones(vec2 p, float cell, float share, float size, float pixel) {
	vec2 grid = p / cell;
	vec2 square = floor(grid);
	vec2 at = 0.25 + 0.5 * vec2(hash2(square + 3.1), hash2(square + 7.7));
	float radius = size * mix(0.5, 1.3, hash2(square + 11.3));
	vec2 from = (fract(grid) - at) * cell;
	float there = step(hash2(square + 17.9), share);
	float width = 2.0 * radius / pixel;
	return there * vec2(
			clamp(width * 0.5 - length(from * vec2(1.0, 1.3)) / pixel + 0.5, 0.0, 1.0),
			clamp(width * 0.5 - length((from - radius * vec2(0.5, 0.6)) * vec2(1.0, 1.3)) / pixel
			+ 0.5, 0.0, 1.0)) * min(width, 1.0);
}

// Un gradino netto in `edge`, largo un pixel (così non fa scalette).
float cut(float edge, float value) {
	return clamp((value - edge) / max(fwidth(value), 1e-6) + 0.5, 0.0, 1.0);
}

// Quanto un pixel è coperto da una riga larga `width` pixel, a `gap` pixel dal
// suo centro. Una riga più sottile di un pixel sbiadisce invece di sfarfallare.
float ink(float gap, float width) {
	return clamp(width * 0.5 - gap + 0.5, 0.0, 1.0) * min(width, 1.0);
}

// Un'immagine della mappa letta con una curva morbida fra i punti (16 punti
// invece di 4): i confini tagliati a metà vengono lisci, senza spigoli.
// `spot` va da 0 a 1 sul terreno: gli estremi cadono sul centro dei punti ai bordi.
vec4 smooth_sample(sampler2D map, vec2 spot) {
	vec2 size = vec2(textureSize(map, 0));
	spot *= size - 1.0;
	vec2 base = floor(spot);
	vec2 f = spot - base;
	vec2 f2 = f * f;
	vec2 f3 = f2 * f;
	vec2 w0 = (1.0 - 3.0 * f + 3.0 * f2 - f3) / 6.0;
	vec2 w1 = (4.0 - 6.0 * f2 + 3.0 * f3) / 6.0;
	vec2 w3 = f3 / 6.0;
	vec2 low = w0 + w1;
	vec2 high = 1.0 - low;
	vec2 a = (base - 0.5 + w1 / low) / size;
	vec2 b = (base + 1.5 + w3 / high) / size;
	return texture(map, a) * low.x * low.y + texture(map, vec2(b.x, a.y)) * high.x * low.y
			+ texture(map, vec2(a.x, b.y)) * low.x * high.y + texture(map, b) * high.x * high.y;
}

void fragment() {
	vec2 map_uv = (world_position.xz - map_rect.xy) / map_rect.zw;
	vec3 baked = smooth_sample(light_map, map_uv).rgb;
	vec3 mask = smooth_sample(mask_map, map_uv).rgb;
	// Pendenza e quota: lisce dall'immagine per il terreno, dalla forma per il resto.
	vec3 relief = smooth_sample(relief_map, map_uv).rgb;
	vec3 normal;
	vec2 slope;
	float height = world_position.y;
	if (mesh_normals) {
		normal = normalize(world_normal);
		slope = -normal.xz / max(normal.y, 0.05);
		mask.rg = vec2(1.0, 0.0);
	} else {
		slope = relief.rg;
		normal = normalize(vec3(-slope.x, 1.0, -slope.y));
		// Sul piano la quota liscia dell'immagine, perché le curve di livello
		// non facciano spigoli; sulle pareti quella vera della forma, perché
		// le righe degli strati stiano dove sta la roccia.
		height = mix(relief.b, height, smoothstep(wall_slope_from, wall_slope_to, 1.0 - normal.y));
	}
	float steep = 1.0 - normal.y;
	// Quante unità di superficie copre un pixel.
	float pixel = max(length(fwidth(world_position)) * 0.7, 1e-5);

	// Roccia o sabbia; il bagnato; parete o piano. Tutti tagli netti. Le sponde
	// bagnate non sono pareti: niente strati né cenge, solo il fondo scuro del
	// torrente.
	float wet = cut(0.5, mask.g);
	float rock = max(cut(0.5, mask.r), cut(rock_slope_from, steep)) * (1.0 - wet);
	float wall = cut(0.5 * (wall_slope_from + wall_slope_to), steep) * (1.0 - wet);

	// Gli strati: ogni banco ha tre strati di spessore diverso. Sulle pareti
	// ondeggiano, e ci arrivano piano perché le righe non saltino al piede.
	float level = (height + (mask.b - 0.5) * strata_wobble
			* smoothstep(wall_slope_from, wall_slope_to, steep) * (1.0 - wet)) / strata_thickness;
	float level_pixel = max(fwidth(level), 1e-6);
	float bed = floor(level);
	float inside = level - bed;
	float first = 0.26 + 0.14 * hash(bed * 3.0 + 1.0);
	float second = 0.6 + 0.14 * hash(bed * 3.0 + 2.0);
	float layer = bed * 3.0 + step(first, inside) + step(second, inside);
	// Il confine di strato più vicino, e quale è.
	float gap = inside;
	float line_id = bed * 3.0;
	if (abs(inside - first) < gap) {
		gap = abs(inside - first);
		line_id = bed * 3.0 + 1.0;
	}
	if (abs(inside - second) < gap) {
		gap = abs(inside - second);
		line_id = bed * 3.0 + 2.0;
	}
	if (1.0 - inside < gap) {
		gap = 1.0 - inside;
		line_id = bed * 3.0 + 3.0;
	}
	// Sulle pareti i banchi si raccolgono in fasce: una fascia comincia dal
	// banco più vicino, scendendo, che ne apre una.
	float band = bed - 4.0;
	for (int below = 3; below >= 0; below--) {
		float candidate = bed - float(below);
		band = hash(candidate + 0.3) < band_share ? candidate : band;
	}
	// Righe a inchiostro, ognuna col suo spessore, che ogni tanto si
	// interrompono: sempre fra due fasce, solo alcune fra i banchi e dentro.
	float between_beds = 1.0 - step(0.5, mod(line_id, 3.0));
	float between_bands = between_beds * step(hash(line_id / 3.0 + 0.3), band_share);
	float weight = mix(0.6, 1.4, hash(line_id + 0.37)) * mix(1.0, band_line, between_bands);
	float along = soft_noise(world_position.xz / line_break_length + line_id * 5.17);
	float share = mix(inner_line_share, bed_line_share, between_beds);
	float drawn = max(between_bands, cut(line_break, along) * step(hash(line_id + 0.71), share));
	float wall_ink = ink(gap / level_pixel, line_width * weight / pixel) * drawn * wall;
	// Le cenge: la striscia in cima al banco, che sporge (ledge) o rientra (notch).
	float kind = hash(bed + 0.61);
	float strip_from = 1.0 - ledge_size * mix(0.45, 1.0, hash(bed + 0.83));
	float strip = clamp((inside - strip_from) / level_pixel + 0.5, 0.0, 1.0)
			* clamp((1.0 - inside) / level_pixel + 0.5, 0.0, 1.0) * wall * rock;
	float ledge = strip * step(kind, ledge_share);
	float notch = strip * step(1.0 - notch_share, kind);
	// Sul piano: il nastro sul bordo del gradino, che guarda dove scende il terreno.
	float toward_sun = dot(-slope, sun_direction.xz)
			/ max(length(slope) * length(sun_direction.xz), 1e-6);
	float step_ink = ink(gap / level_pixel, step_width * abs(toward_sun) / pixel)
			* cut(step_slope_from, length(slope)) * (1.0 - wall) * rock * (mesh_normals ? 0.0 : 1.0);
	float lit_step = cut(0.0, toward_sun);

	// Le giunture: sulle pareti ogni banco è tagliato in blocchi da crepe
	// che scendono serpeggiando, messe a caso e diverse da un banco all'altro.
	vec2 across = world_position.xz / joint_spacing;
	vec2 across_pixel = max(fwidth(across), vec2(1e-6));
	// Una parete che guarda nord o sud si taglia con piani x = costante, le altre con z.
	float use_x = step(abs(normal.x), abs(normal.z));
	float sway = (soft_noise(vec2(level * 4.0, bed * 3.7)) - 0.5) * joint_wobble / joint_spacing;
	float run = mix(across.y, across.x, use_x) + hash(bed + 0.9) * 10.0 + sway;
	float run_pixel = mix(across_pixel.y, across_pixel.x, use_x);
	float slot = floor(run);
	float joint_at = slot + 0.25 + 0.5 * hash(slot * 1.31 + bed * 0.77);
	float has_joint = step(hash(slot * 2.17 + bed * 1.13), joint_share);
	float joint_ink = ink(abs(run - joint_at) / run_pixel, line_width * 0.8 / pixel)
			* has_joint * wall * rock;

	// I sassolini sul piano, e la ghiaia fitta nel letto del torrente.
	vec2 pebble = stones(world_position.xz, pebble_cell, pebble_share * (1.0 - wall) * (1.0 - wet),
			pebble_size, pixel);
	pebble = max(pebble, stones(world_position.xz, gravel_cell, gravel_share * wet, gravel_size, pixel));
	float stone = mesh_normals ? 0.0 : pebble.x;
	float stone_shadow = mesh_normals ? 0.0 : pebble.y;

	// Le crepe della roccia del piano: a chiazze, serpeggianti, interrotte.
	vec2 swayed = world_position.xz + crack_wobble * (vec2(soft_noise(world_position.xz * 0.7 + 3.3),
			soft_noise(world_position.xz * 0.7 + 47.1)) - 0.5);
	float cracked = cut(crack_from, soft_noise(world_position.xz / crack_patch + 31.7))
			* cut(crack_break, soft_noise(world_position.xz / line_break_length + 71.3))
			* rock * (1.0 - wall) * (1.0 - wet);
	float crack_ink = 0.0;
	if (cracked > 0.0) {
		crack_ink = cracked * ink(cell_edge(swayed / crack_cell) * crack_cell / pixel,
				crack_width / pixel);
	}

	// Il colore della superficie, a moltiplicare il tono. Sul piano gli strati
	// sono più chiari salendo; sulla roccia ognuno ha uno dei tre toni.
	float pick = hash(band + 0.5);
	float layer_tone = pick < 0.34 ? strata_tones.x : (pick < 0.67 ? strata_tones.y : strata_tones.z);
	float layer_height = (layer / 3.0 + 0.17) * strata_thickness;
	float floor_tone = mix(floor_low_tone, floor_high_tone,
			clamp((layer_height - floor_low) / (floor_high - floor_low), 0.0, 1.0))
			+ (hash(layer + 0.19) - 0.5) * 2.0 * floor_step_tone * rock;
	// La cima di una roccia è una faccia sola: niente gradini, un tono solo, che
	// dipende da come pende (è uguale su tutta la faccia).
	if (mesh_normals) {
		float swing = abs(fract(dot(normal.xz, vec2(9.7, 13.2))) * 2.0 - 1.0);
		floor_tone = floor_high_tone + top_tone * (swing * 2.0 - 1.0);
	}
	vec3 surface = mix(vec3(floor_tone), rock_tint * mix(floor_tone, layer_tone, wall), rock);
	surface *= mix(vec3(1.0), wet_tint, wet);
	surface *= mix(1.0, step_shade, step_ink * (1.0 - lit_step));
	surface *= mix(1.0, crack_tone, crack_ink * (1.0 - step_ink));
	surface *= mix(1.0, line_tone, max(wall_ink, joint_ink));
	surface *= mix(1.0, pebble_shadow, stone_shadow * (1.0 - stone));
	surface *= mix(1.0, pebble_light, stone);

	// I tre toni.
	float facing = dot(normal, sun_direction);
	// Il terreno è al sole o no; una roccia lo è dal filo dell'ombra in su.
	float shadow_top = relief.b + baked.b * shade_ceiling;
	float sunlit = mesh_normals ? cut(-shade_bias, world_position.y - shadow_top) : cut(0.5, baked.r);
	// In luce stanno solo le facce di roccia girate verso il sole: il piano al
	// sole è il tono di mezzo, e la luce la prendono i bordi dei suoi gradini.
	float in_light = cut(light_from, facing) * sunlit * wall;
	// La cima di una roccia, comunque penda, sta al sole: la spengono solo le ombre.
	float turned_away = mesh_normals ? wall : 1.0;
	float open = mesh_normals ? 1.0 : cut(corner_shade_below, baked.g);
	float in_shade = 1.0 - mix(1.0, cut(shade_below, facing), turned_away) * sunlit * open;
	// Quanto è in luce: 0 = in ombra, 1 = tono di mezzo, 2 = in luce. Una cengia
	// che sporge sale di un tono, una che rientra scende di uno.
	float tone = clamp(1.0 + in_light - in_shade + ledge - notch, -1.0, 2.0);
	vec3 color = mix(mix(shade_color, mid_color, clamp(tone, 0.0, 1.0)), light_color,
			clamp(tone - 1.0, 0.0, 1.0)) * surface;
	// Sotto l'ombra non c'è un altro tono: una rientranza in ombra è inchiostro.
	color *= mix(1.0, line_tone, clamp(-tone, 0.0, 1.0));
	// I gradini che guardano il sole prendono un po' della riga di luce.
	color = mix(color, rim_color, step_rim * step_ink * lit_step * (1.0 - in_shade));

	// La riga di luce sugli spigoli in alto. Sul terreno è larga uguale
	// dappertutto, e sempre più sottile dove lo spigolo si smussa, fino a finire
	// in punta; le rocce hanno la loro, qui sotto.
	float rim_taper = smoothstep(rim_corner_from, rim_corner_to, baked.g);
	float rim = ink(abs(steep - rim_slope) / max(fwidth(steep), 1e-6), rim_width * rim_taper / pixel)
			* (1.0 - wet);
	if (mesh_normals) {
		// Le righe sugli spigoli delle rocce, e il tono dei fianchi.
		float edge_pixel = max(fwidth(face_edge.y), 1e-6);
		float sunny = step(1.01, face_edge.x);
		float rim_share = mix(max(face_edge.x - 0.5, 0.0) * 2.0, face_edge.x - 1.0, sunny);
		// Da che parte sta lo spigolo: dove la distanza da lui cala, sulla faccia.
		vec3 toward_edge = cross(normal, dFdy(world_position)) * dFdx(face_edge.y)
				- cross(normal, dFdx(world_position)) * dFdy(face_edge.y);
		toward_edge *= sign(dot(cross(dFdx(world_position), dFdy(world_position)), normal));
		float edge_sun = dot(toward_edge.xz, sun_direction.xz)
				/ max(length(toward_edge.xz) * length(sun_direction.xz), 1e-9);
		float is_ink = step(0.25, face_edge.x) * step(rim_share, 0.01);
		rim = ink(face_edge.y / edge_pixel, 2.0 * edge_rim_width * rim_share
				* mix(mix(edge_rim_least, 1.0, 0.5 + 0.5 * edge_sun), step(edge_sun_from, edge_sun), sunny)
				/ edge_pixel);
		float side = facing > side_from ? side_tone : (facing < side_dark_below ? side_dark_tone : 1.0);
		color *= mix(1.0, side, wall * (1.0 - in_light));
		color *= mix(1.0, line_tone, is_ink
				* ink(face_edge.y / edge_pixel, 2.0 * edge_ink_width / edge_pixel));
	}
	color = mix(color, rim_color, rim);

	// La foschia: in lontananza e nel fondo.
	float far = max(length(VERTEX) - fog_start, 0.0);
	float deep = max(fog_top - world_position.y, 0.0);
	float clear = exp(-fog_density * (far + deep * fog_depth_gain));
	ALBEDO = mix(fog_color, color, clear);
}
