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
// Gli sprite non mostrano l'elemento del nemico con il colore: lo dicono uno
// o due tondini in alto a sinistra (il secondo numero del dato extra, per
// 256, contiene i due elementi).
// Animazione degli sprite (il disegno è uno solo, lo muove questo shader):
// da fermo respira, in cammino saltella, colpito si schiaccia, quando colpisce
// il domatore si gonfia. Il terzo numero del dato extra dice quanto: la parte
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

// I numeri dell'animazione arrivano da data/config/sprite_anim.tres.
uniform float anim_time = 0.0;
uniform vec2 tamer_position = vec2(0.0);
uniform float breath_amount = 0.0;
uniform float breath_seconds = 1.0;
uniform float hop_length = 1.0;
uniform float hop_height = 0.0;
uniform float hop_stretch = 0.0;
uniform float hit_squash = 0.0;
uniform float attack_pop_amount = 0.0;

const float FLASH_STEPS = 15.0;
const float POP_SHIFT = 16.0;
const float MOVE_BLEND_MAX = 0.99;
// Ogni nemico respira con un ritardo diverso, per non andare all'unisono.
const float BREATH_OFFSET = 0.618;

varying vec4 ring_color;
// Un numero diverso per ogni nemico, perché tremolio e gocce non vadano all'unisono.
varying flat float instance_seed;

void vertex() {
	ring_color = INSTANCE_CUSTOM;
	instance_seed = float(INSTANCE_ID);
	if (COLOR.a < 0.99) {
		float whole = floor(INSTANCE_CUSTOM.b);
		float hit = mod(whole, POP_SHIFT) / FLASH_STEPS;
		float pop = sin(PI * floor(whole / POP_SHIFT) / FLASH_STEPS) * attack_pop_amount;
		float walk = fract(INSTANCE_CUSTOM.b) / MOVE_BLEND_MAX;
		vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float hop = abs(sin(PI * distance(origin.xz, tamer_position) / hop_length)) * walk;
		float breath = sin(TAU * (anim_time / breath_seconds + float(INSTANCE_ID) * BREATH_OFFSET))
				* breath_amount * (1.0 - walk);
		float tall = 1.0 + breath + hop * hop_stretch - hit * hit_squash + pop;
		float wide = 1.0 - breath * 0.5 - hop * hop_stretch * 0.5 + hit * hit_squash * 0.5 + pop;
		// I piedi (bordo basso del riquadro) restano fermi a terra.
		VERTEX.y = (VERTEX.y + 0.5) * tall - 0.5 + hop * hop_height;
		VERTEX.x *= wide;
	}
}

// Un tondino con il bordo scuro: risponde quanto è coperto il punto (0 o 1)
// e scrive il colore in "color".
bool pip(vec2 uv, vec2 center, vec3 fill, inout vec3 color) {
	float d = length(uv - center);
	if (d > PIP_RADIUS) {
		return false;
	}
	color = d > PIP_RADIUS * 0.7 ? PIP_BORDER : fill;
	return true;
}

// Come pip, ma a forma di rombo: è il segno lasciato da un colpo.
bool diamond(vec2 uv, vec2 center, vec3 fill, inout vec3 color) {
	vec2 offset = abs(uv - center);
	float d = offset.x + offset.y;
	if (d > MARK_RADIUS) {
		return false;
	}
	color = d > MARK_RADIUS * 0.7 ? PIP_BORDER : fill;
	return true;
}

// Il punto esclamativo del terrore, in alto al centro, con il bordo scuro.
bool bang(vec2 uv, inout vec3 color) {
	vec2 c = uv - vec2(0.5, 0.0);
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
	int code = int(ring_color.a * 1024.0 + 0.5);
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
	if (mark > 0 && !covered) {
		covered = diamond(UV, vec2(1.0 - MARK_RADIUS, MARK_RADIUS), element_colors[mark], overlay);
	}
	if (is_sprite && !covered) {
		int elements = int(ring_color.g * 256.0 + 0.5);
		int first = elements & 15;
		int second = elements >> 4;
		if (first > 0) {
			covered = pip(UV, vec2(PIP_ROW, PIP_ROW), element_colors[first], overlay);
		}
		if (second > 0 && !covered) {
			covered = pip(UV, vec2(PIP_ROW + PIP_RADIUS * 2.2, PIP_ROW), element_colors[second], overlay);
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
		float light = COLOR.r / SPRITE_TINT;
		vec3 color = light > 1.0 ? mix(texel.rgb, vec3(1.0), light - 1.0) : texel.rgb * light;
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
}
