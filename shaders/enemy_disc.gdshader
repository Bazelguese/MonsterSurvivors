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
// Il quarto numero del dato extra, per 1024, è un codice: i primi sei bit
// sono gli stati a tempo (1 rallentato, 2 stordito, 4 prende più danno,
// 8 bruciatura, 16 sanguinamento, 32 terrorizzato), il resto è il segno
// dell'ultimo elemento che ha colpito il nemico (0 = nessuno).
// Disco: rallentato = bordo verde, prende più danno = bordo ruggine,
// corrotto = bordo rosa, stordito = punto giallo al centro, bruciatura =
// anello arancio-rosso che tremola, sanguinamento = anello rosso scuro.
// Sprite: una velatura dello stesso colore; la bruciatura tremola, chi
// sanguina perde gocce rosso scuro che scendono, chi è corrotto pulsa di rosa.
// Terrorizzato: velatura pallida e un punto esclamativo bianco in alto al centro.
// Il segno è un rombo in alto a destra, del colore dell'elemento.
// Se il quarto numero è negativo l'élite si sta purificando (patto di
// reclutamento): -quarto numero (0-1) dice quanto è svanita la corruzione;
// stati, segno e tondini non ci sono più.
// Gli sprite non mostrano l'elemento del nemico con il colore: lo dicono uno
// o due tondini in alto a sinistra (il secondo numero del dato extra, per
// 256, contiene i due elementi).
// Animazione degli sprite (il disegno è uno solo, lo muove questo shader):
// da fermo respira, in cammino saltella piegato in avanti, colpito si schiaccia
// e rincula, quando colpisce il domatore si gonfia e scatta verso di lui. Il terzo numero del dato extra dice quanto: la parte
// intera è il colpo subito (0-15) più 16 volte il colpo dato (0-15), i
// decimali quanto sta camminando (0 = fermo). Il saltello segue la strada fatta verso
// il domatore, quindi in Focus rallenta da solo; il respiro segue anim_time,
// che l'orda manda in secondi di gioco.

const vec3 SLOW_COLOR = vec3(0.35, 1.0, 0.3);
const vec3 STUN_COLOR = vec3(1.0, 0.95, 0.3);
const vec3 VULNERABLE_COLOR = vec3(0.85, 0.4, 0.1);
const vec3 BURN_COLOR = vec3(1.0, 0.4, 0.06);
const vec3 BLEED_COLOR = vec3(0.45, 0.0, 0.03);
const vec3 TERROR_VEIL = vec3(0.85, 0.9, 1.0);
const vec3 TERROR_ICON = vec3(1.0);
const vec3 CORRUPT_COLOR = vec3(0.95, 0.3, 0.7);
// Gocce di sangue: quante colonne, quanto grandi, quanto veloci (giri al secondo di gioco).
const float DROP_COLUMNS = 3.0;
const float DROP_RADIUS = 0.035;
const float DROP_SPEED = 0.6;
// Tremolio della bruciatura: quanto e quanto veloce.
const float BURN_FLICKER = 0.18;
const float BURN_FLICKER_SPEED = 14.0;
const float PIP_RADIUS = 0.11;
const float PIP_ROW = 0.14;
const float MARK_RADIUS = 0.2;
const vec3 PIP_BORDER = vec3(0.03);
const float SPRITE_TINT = 0.5;
const float SPRITE_LAYERS_SCALE = 32.0;
const float STATUS_VEIL = 0.35;

// Sprite lisci (non pixel art): filtro lineare con le mipmap, cosi' rimpiccioliti non tremolano.
uniform sampler2DArray sprites : source_color, filter_linear_mipmap;
// I colori degli elementi, nell'ordine della tabella; il primo è "nessuno".
uniform vec3 element_colors[9] : source_color;
// Il numero del segno della Corruzione (0 = nessuno): chi lo porta è corrotto.
uniform int corruption_mark = 0;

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
// Quanto è trasparente questo nemico (0 = per niente) e se mostra i segni.
varying flat float see_through;
varying flat float icons_shown;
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
	corruption_anchor = base.xz;
	lit = vec3(0.0);
	for (int k = 0; k < LIGHTS; k++) {
		float near = clamp(1.0 - distance(base.xz, light_spots[k].xy) / max(light_spots[k].z, 0.001), 0.0, 1.0);
		lit += light_glows[k] * near * near;
	}
	lit *= light_gain;
	icons_shown = 1.0;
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
		bool in_front = pv.z > subject_z + 0.3;
		if (in_front && ground > area_radius && distance(s, sa + sab * u) < reach) {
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

// Una goccia di sangue che scende: vero se il punto è dentro una goccia.
bool blood_drop(vec2 uv, float seed) {
	float column = floor(uv.x * DROP_COLUMNS);
	float x = (column + 0.5) / DROP_COLUMNS;
	float y = 0.3 + 0.7 * fract(anim_time * DROP_SPEED + column * 0.37 + seed);
	vec2 d = (uv - vec2(x, y)) * vec2(1.0, 0.6);
	return length(d) < DROP_RADIUS;
}

void fragment() {
	if (see_through > 0.0) {
		ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
		if (DITHER[cell.y * 4 + cell.x] / 16.0 < see_through * see_through_share) {
			discard;
		}
	}
	float purify = clamp(-ring_color.a, 0.0, 1.0);
	int code = int(max(ring_color.a, 0.0) * 1024.0 + 0.5);
	int status = code & 63;
	int mark = code >> 6;
	bool is_sprite = COLOR.a < 0.99;
	bool corrupted = corruption_mark > 0 && mark == corruption_mark;
	float flicker = sin(anim_time * BURN_FLICKER_SPEED + UV.y * 12.0 + instance_seed) * BURN_FLICKER;
	vec3 overlay = vec3(0.0);
	bool covered = false;
	if ((status & 32) != 0) {
		covered = bang(UV, overlay);
	}
	if (mark > 0 && !covered && icons_shown > 0.5) {
		covered = diamond(UV, vec2(1.0 - MARK_RADIUS * icon_scale, MARK_RADIUS * icon_scale), element_colors[mark], overlay);
	}
	if (is_sprite && !covered && show_element_pips && purify <= 0.0 && icons_shown > 0.5) {
		int elements = int(ring_color.g * 256.0 + 0.5);
		int first = elements & 15;
		int second = elements >> 4;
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
		vec3 color = light > 1.0 ? mix(body, vec3(1.0), light - 1.0) : body * light;
		if ((status & 1) != 0) {
			color = mix(color, SLOW_COLOR, STATUS_VEIL);
		}
		if ((status & 4) != 0) {
			color = mix(color, VULNERABLE_COLOR, STATUS_VEIL);
		}
		if (corrupted) {
			color = mix(color, CORRUPT_COLOR, STATUS_VEIL * (0.75 + 0.25 * sin(anim_time * 4.0)));
		}
		if ((status & 8) != 0) {
			color = mix(color, BURN_COLOR, STATUS_VEIL + flicker);
		}
		if ((status & 16) != 0) {
			color = mix(color, BLEED_COLOR, STATUS_VEIL);
			if (blood_drop(UV, instance_seed * 0.13)) {
				color = BLEED_COLOR;
			}
		}
		if ((status & 32) != 0) {
			color = mix(color, TERROR_VEIL, STATUS_VEIL);
		}
		if ((status & 2) != 0) {
			color = mix(color, STUN_COLOR, STATUS_VEIL);
		}
		ALBEDO = color;
	} else {
		float d = length(UV * 2.0 - 1.0);
		if (d > 1.0) {
			discard;
		}
		vec3 body = mix(COLOR.rgb, ring_color.rgb, step(0.5, d));
		vec3 border = (status & 1) != 0 ? SLOW_COLOR : ((status & 4) != 0 ? VULNERABLE_COLOR : (corrupted ? CORRUPT_COLOR : body * 0.3));
		vec3 color = mix(body, border, step(0.8, d));
		if ((status & 32) != 0) {
			color = mix(color, TERROR_VEIL, STATUS_VEIL);
		}
		if ((status & 8) != 0 && d > 0.28 && d < 0.4) {
			color = BURN_COLOR * (1.0 + flicker);
		}
		if ((status & 16) != 0 && d > 0.55 && d < 0.68) {
			color = BLEED_COLOR;
		}
		if ((status & 2) != 0 && d < 0.2) {
			color = STUN_COLOR;
		}
		ALBEDO = color;
	}
	ALBEDO += lit;
}
