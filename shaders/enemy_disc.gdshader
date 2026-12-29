shader_type spatial;
render_mode unshaded;
// Nemico segnaposto. Due modi, scelti dall'alfa del colore d'istanza:
// - alfa 1: un disco su un quad, con il bordo scuro. Il centro ha il colore del
//   primo tipo (colore d'istanza del MultiMesh), la fascia attorno quello del
//   secondo (dato extra d'istanza);
// - alfa minore di 1: uno sprite della pila "sprites" (l'alfa dice quale).
//   Il colore d'istanza è una tinta grigia di partenza (0,5): più scuro vuol dire
//   "a terra", più chiaro vuol dire "evidenziato in mira". Il primo numero del
//   dato extra (che per i dischi è il rosso della fascia) dice se specchiarlo.
// Il quarto numero del dato extra, per 32768, è un codice: i primi undici bit
// sono gli stati a tempo (1 rallentato, 2 stordito, 4 armatura rotta,
// 8 bruciatura, 16 sbilanciato, 32 terrorizzato, 64 indebolito, 128 confuso,
// 256 carico, 512 corrotto, 1024 all'amo), il resto è il segno dell'ultimo
// elemento che ha colpito il nemico (0 = nessuno). All'amo (l'esca della
// tartaruga) non è lo stato di un elemento: la sua tessera è tonda, del
// colore hooked_color dei numeri degli stati.
// Gli stati si vedono come tessere quadrate in fila sotto i piedi, una per
// stato, del colore dell'elemento che ce l'ha come stato (state_colors; lo
// stordito bianco): lo sprite resta com'è, quindi niente colore
// dell'elemento sul nemico e occhi rossi sempre visibili (le tessere stanno
// sotto, lontano dalla faccia). La bruciatura tremola, il carico lampeggia.
// Terrorizzato: un punto esclamativo bianco in alto al centro (niente tessera).
// Presagio (la falena): un occhio rosa in alto al centro, più aperto se ne ha di più; col
// terrore si vede il punto esclamativo.
// Il segno è un rombo in alto a destra, del colore dell'elemento; gli elementi
// del nemico sono tondini in alto a sinistra: tondo = elemento, rombo = segno,
// quadrato = stato.
// Se il quarto numero è negativo l'élite si sta purificando (patto di
// reclutamento): -quarto numero (0-1) dice quanto è svanita la corruzione;
// stati, segno e tondini non ci sono più.
// Gli sprite non mostrano l'elemento del nemico con il colore: lo dicono uno
// o due tondini in alto a sinistra (il secondo numero del dato extra, per
// 256, contiene i due elementi e, sopra i primi otto bit, i presagi).
// Animazione degli sprite (il disegno è uno solo, lo muove questo shader):
// da fermo respira, in cammino saltella piegato in avanti, colpito si schiaccia
// e rincula, quando colpisce il domatore si gonfia e scatta verso di lui. Il terzo numero del dato extra dice quanto: la parte
// intera è il colpo subito (0-15) più 16 volte il colpo dato (0-15), i
// decimali quanto sta camminando (0 = fermo). Il saltello segue la strada fatta verso
// il domatore, quindi in Focus rallenta da solo; il respiro segue anim_time,
// che l'orda manda in secondi di gioco.

const vec3 STUN_COLOR = vec3(0.95);
const vec3 TERROR_ICON = vec3(1.0);
// Gli stati: quanti bit, quali non hanno la tessera (il terrore ha il "!"),
// i bit di bruciatura e carico (che si muovono) e quello di all'amo (che non
// è lo stato di un elemento: la sua tessera è tonda).
const int STATUS_BITS = 11;
const int STATUS_STUN_BIT = 2;
const int STATUS_BURN_BIT = 8;
const int STATUS_TERROR_BIT = 32;
const int STATUS_CHARGED_BIT = 256;
const int STATUS_HOOKED_BIT = 1024;
// Le tessere degli stati: metà lato, distanza fra due centri (con tanti stati
// si stringono per stare nel riquadro: al massimo TILE_ROW_WIDTH in tutto),
// altezza della fila (in quota del riquadro, dall'alto), quanto lampeggia il carico.
const float TILE_HALF = 0.085;
const float TILE_STEP = 0.2;
const float TILE_ROW_WIDTH = 0.96;
const float TILE_ROW = 0.9;
const float CHARGE_BLINK_SPEED = 6.0;
// Tremolio della bruciatura: quanto e quanto veloce.
const float BURN_FLICKER = 0.18;
const float BURN_FLICKER_SPEED = 14.0;
const float PIP_RADIUS = 0.11;
const float PIP_ROW = 0.14;
const float MARK_RADIUS = 0.2;
const vec3 PIP_BORDER = vec3(0.03);
const vec3 STONE_DARK = vec3(0.3, 0.235, 0.165);
const vec3 STONE_LIGHT = vec3(0.98, 0.87, 0.66);
// Quanti quadretti per lato: come i pixel del disegno.
const float STONE_GRAIN = 64.0;
// L'occhio del presagio: metà larghezza, l'iride e il bianco.
const float OMEN_HALF = 0.19;
const vec3 OMEN_IRIS = vec3(1.0, 0.16, 0.5);
const vec3 OMEN_WHITE = vec3(1.0, 0.72, 0.86);
const float SPRITE_TINT = 0.5;
const float SPRITE_LAYERS_SCALE = 128.0;

// Sprite lisci (non pixel art): filtro lineare con le mipmap, cosi' rimpiccioliti non tremolano.
uniform sampler2DArray sprites : source_color, filter_linear_mipmap;
// I colori degli elementi, nell'ordine della tabella; il primo è "nessuno".
uniform vec3 element_colors[9] : source_color;
// Il colore della tessera di ogni stato, un posto per bit (lo mette l'orda:
// il colore dell'elemento che ce l'ha come stato).
uniform vec3 state_colors[11] : source_color;

#include "res://shaders/terrain.gdshaderinc"
#include "res://shaders/enemy_anim.gdshaderinc"
// La corruzione (sagoma viola con gli occhi rossi): spenta finché qualcuno non
// accende corruption_on (l'orda la accende con CorruptionConfig).
#include "res://shaders/corruption.gdshaderinc"
// I tondini degli elementi in alto a sinistra sugli sprite.
uniform bool show_element_pips = true;
// Le icone (tondini, segno, terrore) crescono col riquadro solo fino a un
// riquadro di questo lato (unità): sui più grandi (élite) restano di quella
// grandezza, nel loro angolo. 0 = crescono sempre.
uniform float icon_size_cap = 0.0;

// La luce degli effetti a volume: per ognuna dove sta sul terreno (x, z) e fin
// dove arriva, e il suo colore già moltiplicato per la forza del momento.
const int LIGHTS = 8;
uniform vec3 light_spots[8];
uniform vec3 light_glows[8];
uniform float light_gain = 0.0;

varying vec4 ring_color;
varying vec3 lit;
// Un numero diverso per ogni nemico, perché tremolio e gocce non vadano all'unisono.
varying flat float instance_seed;
// Dove sta il nemico nel mondo (x, z): punto di partenza stabile per la corruzione.
varying vec2 corruption_anchor;
// Quanto rimpicciolire le icone in questo riquadro (1 = come sempre).
varying flat float icon_scale;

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
// Quanto è trasparente questo nemico (0 = per niente) e se mostra i segni.
varying flat float see_through;
varying flat float icons_shown;
// Nelle scene niente segni sopra i nemici: 1 = spenti.
uniform float icons_off = 0.0;
// Soglie di una griglia 4x4 per i puntini (sparisce prima chi ha la soglia bassa).
const float DITHER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void vertex() {
	ring_color = INSTANCE_CUSTOM;
	instance_seed = float(INSTANCE_ID);
	float quad_side = length(MODEL_MATRIX[0].xyz);
	icon_scale = icon_size_cap > 0.0 ? min(1.0, icon_size_cap / max(quad_side, 0.001)) : 1.0;
	if (COLOR.a < 0.99) {
		VERTEX = enemy_pose(VERTEX, COLOR, INSTANCE_CUSTOM, MODEL_MATRIX, INSTANCE_ID);
	}
	// La luce degli effetti vicini (scoppi, fulmini) accende lo sprite per un attimo.
	vec3 base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// Col rilievo tutto il nemico sale, o scende sotto lo zero, alla quota del
	// terreno sotto i suoi piedi.
	if (terrain_size > 0.0) {
		float hill = ground_at((MODEL_MATRIX * vec4(0.0, -0.5, 0.0, 1.0)).xz);
		VERTEX += (inverse(MODEL_MATRIX) * vec4(0.0, hill, 0.0, 0.0)).xyz;
		base.y += hill;
	}
	corruption_anchor = base.xz;
	lit = vec3(0.0);
	for (int k = 0; k < LIGHTS; k++) {
		float near = clamp(1.0 - distance(base.xz, light_spots[k].xy) / max(light_spots[k].z, 0.001), 0.0, 1.0);
		lit += light_glows[k] * near * near;
	}
	lit *= light_gain;
	icons_shown = 1.0 - icons_off;
	see_through = 0.0;
	if (burst_amount > 0.0) {
		vec2 along = focus_b.xz - focus_a.xz;
		float t = clamp(dot(base.xz - focus_a.xz, along) / max(dot(along, along), 1e-6), 0.0, 1.0);
		float ground = distance(base.xz, focus_a.xz + along * t);
		icons_shown = ground <= icon_radius ? 1.0 : 1.0 - burst_amount;
		// Visto dalla camera: sta davanti al protagonista e lo copre?
		vec3 pv = (VIEW_MATRIX * vec4(base, 1.0)).xyz;
		vec3 av = (VIEW_MATRIX * vec4(focus_a, 1.0)).xyz;
		vec3 bv = (VIEW_MATRIX * vec4(focus_b, 1.0)).xyz;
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
}

// Un tondino con il bordo scuro: risponde quanto è coperto il punto (0 o 1)
// e scrive il colore in "color".
bool pip(vec2 uv, vec2 center, vec3 fill, inout vec3 color) {
	float d = length(uv - center) / icon_scale;
	if (d > PIP_RADIUS) {
		return false;
	}
	color = d > PIP_RADIUS * 0.7 ? PIP_BORDER : fill;
	return true;
}

// Come pip, ma a forma di rombo: è il segno lasciato da un colpo.
bool diamond(vec2 uv, vec2 center, vec3 fill, inout vec3 color) {
	vec2 offset = abs(uv - center) / icon_scale;
	float d = offset.x + offset.y;
	if (d > MARK_RADIUS) {
		return false;
	}
	color = d > MARK_RADIUS * 0.7 ? PIP_BORDER : fill;
	return true;
}

// Il punto esclamativo del terrore, in alto al centro, con il bordo scuro.
bool bang(vec2 uv, inout vec3 color) {
	vec2 c = (uv - vec2(0.5, 0.0)) / icon_scale;
	float bar = max(abs(c.x) - 0.035, max(0.03 - c.y, c.y - 0.17));
	float dot_d = length(c - vec2(0.0, 0.235)) - 0.04;
	float d = min(bar, dot_d);
	if (d > 0.022) {
		return false;
	}
	color = d > 0.0 ? PIP_BORDER : TERROR_ICON;
	return true;
}

// Il presagio della falena: un occhio rosa in alto al centro, più aperto a ogni presagio
// (dal terzo in su tutto aperto), con la pupilla a fessura.
bool omen_eye(vec2 uv, int omens, inout vec3 color) {
	vec2 c = (uv - vec2(0.5, 0.11 * icon_scale)) / icon_scale;
	float open = OMEN_HALF * mix(0.34, 0.74, clamp(float(omens - 1) * 0.5, 0.0, 1.0));
	float along = c.x / (OMEN_HALF + 0.035);
	if (abs(along) > 1.0 || abs(c.y) > (open + 0.035) * (1.0 - along * along)) {
		return false;
	}
	along = c.x / OMEN_HALF;
	if (abs(along) > 1.0 || abs(c.y) > open * (1.0 - along * along)) {
		color = PIP_BORDER;
		return true;
	}
	color = abs(c.x) < 0.028 ? PIP_BORDER : (abs(c.x) < 0.085 ? OMEN_IRIS : OMEN_WHITE);
	return true;
}

// Il seme del leone: un ciuffo bianco di soffione sopra la testa, di lato se c'è già l'occhio.
bool seed_tuft(vec2 uv, float aside, inout vec3 color) {
	vec2 c = (uv - vec2(0.5 + aside, 0.10 * icon_scale)) / icon_scale;
	float far = length(c * vec2(1.0, 1.15));
	float spoke = abs(fract(atan(c.y, c.x) / 0.7853981) - 0.5);
	if (far < 0.085 && (far < 0.03 || spoke > 0.24 || far > 0.066)) {
		color = far < 0.03 ? vec3(0.72, 0.80, 0.55) : vec3(1.0, 1.0, 0.96);
		return true;
	}
	if (abs(c.x) < 0.012 && c.y > 0.0 && c.y < 0.17) {
		color = vec3(0.55, 0.72, 0.38);
		return true;
	}
	if (far < 0.105) {
		color = PIP_BORDER;
		return true;
	}
	return false;
}

// Le tessere degli stati, in fila sotto i piedi e centrate: vero se il punto
// è dentro una tessera, e il suo colore va in "color".
bool state_tiles(vec2 uv, int status, float flicker, inout vec3 color) {
	int shown = status & ~STATUS_TERROR_BIT;
	if (shown == 0) {
		return false;
	}
	int count = 0;
	for (int k = 0; k < STATUS_BITS; k++) {
		count += (shown >> k) & 1;
	}
	float step = min(TILE_STEP, TILE_ROW_WIDTH / float(count)) * icon_scale;
	float half_side = min(TILE_HALF, step / icon_scale * 0.42);
	float first = 0.5 - step * float(count - 1) * 0.5;
	float row = 1.0 - (1.0 - TILE_ROW) * icon_scale;
	int index = 0;
	for (int k = 0; k < STATUS_BITS; k++) {
		int bit = 1 << k;
		if ((shown & bit) == 0) {
			continue;
		}
		vec2 offset = abs(uv - vec2(first + step * float(index), row)) / icon_scale;
		index += 1;
		float d = bit == STATUS_HOOKED_BIT ? length(offset) : max(offset.x, offset.y);
		if (d > half_side) {
			continue;
		}
		vec3 fill = bit == STATUS_STUN_BIT ? STUN_COLOR : state_colors[k];
		if (bit == STATUS_BURN_BIT) {
			fill *= 1.0 + flicker;
		} else if (bit == STATUS_CHARGED_BIT) {
			fill = mix(fill, vec3(1.0), 0.5 + 0.5 * sin(anim_time * CHARGE_BLINK_SPEED));
		}
		color = d > half_side * 0.65 ? PIP_BORDER : fill;
		return true;
	}
	return false;
}

// Chi è diventato di pietra (Gatekeeper): il disegno vero in quattro toni d'arenaria, con le
// crepe. Gli occhi restano rossi, come in ogni nemico.
vec3 stone(vec2 uv, float layer, vec4 texel) {
	float lum = dot(texel.rgb, CORRUPTION_LUMA) - dot(uv - 0.5, vec2(-0.5, 0.7)) * 0.45 + 0.2;
	vec2 grain = floor(uv * STONE_GRAIN);
	lum += (corruption_hash(grain) - 0.5) * 0.1;
	float tone = floor(clamp(lum, 0.0, 0.999) * 4.0) / 3.0;
	vec3 color = mix(STONE_DARK, STONE_LIGHT, tone);
	float crack = abs(corruption_noise((grain / STONE_GRAIN) * 4.5 + floor(corruption_anchor * 3.0)) - 0.5);
	color = mix(color, STONE_DARK * 0.55, 1.0 - step(0.028, crack));
	return CORRUPTION_EYE(uv, layer) > 0.5 ? eye_color : color;
}

void fragment() {
	if (see_through > 0.0) {
		ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
		if (DITHER[cell.y * 4 + cell.x] / 16.0 < see_through * see_through_share) {
			discard;
		}
	}
	float purify = clamp(-ring_color.a, 0.0, 1.0);
	int code = int(max(ring_color.a, 0.0) * 32768.0 + 0.5);
	int status = code & 2047;
	int mark = code >> 11;
	bool is_sprite = COLOR.a < 0.99;
	float flicker = sin(anim_time * BURN_FLICKER_SPEED + instance_seed) * BURN_FLICKER;
	vec3 overlay = vec3(0.0);
	bool covered = false;
	if ((status & STATUS_TERROR_BIT) != 0 && icons_off < 0.5) {
		covered = bang(UV, overlay);
	}
	int omens = is_sprite ? (int(ring_color.g * 256.0 + 0.5) >> 8) & 63 : 0;
	if (omens > 0 && !covered && icons_off < 0.5) {
		covered = omen_eye(UV, omens, overlay);
	}
	if (is_sprite && !covered && icons_off < 0.5 && ((int(ring_color.g * 256.0 + 0.5) >> 15) & 1) == 1) {
		covered = seed_tuft(UV, omens > 0 ? 0.24 : 0.0, overlay);
	}
	if (status != 0 && !covered && icons_off < 0.5) {
		covered = state_tiles(UV, status, flicker, overlay);
	}
	if (mark > 0 && !covered && icons_shown > 0.5) {
		covered = diamond(UV, vec2(1.0 - MARK_RADIUS * icon_scale, MARK_RADIUS * icon_scale), element_colors[mark], overlay);
	}
	if (is_sprite && !covered && show_element_pips && purify <= 0.0 && icons_shown > 0.5) {
		int elements = int(ring_color.g * 256.0 + 0.5);
		int first = elements & 15;
		int second = (elements >> 4) & 15;
		if (first > 0) {
			covered = pip(UV, vec2(PIP_ROW, PIP_ROW) * icon_scale, element_colors[first], overlay);
		}
		if (second > 0 && !covered) {
			covered = pip(UV, vec2(PIP_ROW + PIP_RADIUS * 2.2, PIP_ROW) * icon_scale, element_colors[second], overlay);
		}
	}
	if (covered) {
		ALBEDO = overlay;
	} else if (is_sprite) {
		float layer = floor(COLOR.a * SPRITE_LAYERS_SCALE + 0.5) - 1.0;
		float u = ring_color.r > 0.5 ? 1.0 - UV.x : UV.x;
		vec4 texel = texture(sprites, vec3(u, UV.y, layer));
		if (texel.a < 0.5) {
			discard;
		}
		vec3 body = texel.rgb;
		if (corruption_on && purify < 1.0) {
			vec3 corrupt = corrupted_color(vec2(u, UV.y), layer, ring_color.r > 0.5 ? -1.0 : 1.0, corruption_anchor);
			body = mix(corrupt, body, purify);
		}
		float light = COLOR.r / SPRITE_TINT;
		if (((int(ring_color.g * 256.0 + 0.5) >> 14) & 1) == 1) {
			body = stone(vec2(u, UV.y), layer, texel);
			// La pietra resta chiara anche rovesciata a terra.
			light = max(light, 1.0);
		}
		vec3 color = light > 1.0 ? mix(body, vec3(1.0), light - 1.0) : body * light;
		ALBEDO = color;
	} else {
		float d = length(UV * 2.0 - 1.0);
		if (d > 1.0) {
			discard;
		}
		vec3 body = mix(COLOR.rgb, ring_color.rgb, step(0.5, d));
		ALBEDO = mix(body, body * 0.3, step(0.8, d));
	}
	ALBEDO += lit;
}
