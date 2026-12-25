// Se fra un punto e l'occhio c'è la mappa (docs/PIANO_CANYON.md, passo K3b): terreno o
// rocce, mai una figura. I numeri li mette FigureSilhouette.make, dalla stessa tabella che
// usano i sistemi (MapShape.roof_at).
// Il tetto della mappa: rosso = byte alto, verde = byte basso, fra roof_range.x e
// roof_range.y. Due byte non si possono sfumare dalla scheda: si legge punto per punto.
uniform sampler2D roof_map : filter_nearest, repeat_disable;
uniform vec2 roof_range = vec2(0.0, 1.0);
// Il terreno nudo, scritto allo stesso modo, fra ground_range.x e ground_range.y.
uniform sampler2D ground_map : filter_nearest, repeat_disable;
uniform vec2 ground_range = vec2(0.0, 1.0);
// Da dove comincia la tabella (x, z), e il lato di una cella.
uniform vec2 roof_origin = vec2(0.0);
uniform float roof_cell = 1.0;
// Quanti punti si guardano al massimo fra la figura e l'occhio.
uniform int cover_samples = 1;
// Di quanto una superficie disegnata può stare sopra il tetto ed essere ancora la mappa.
uniform float map_slack = 0.0;
// Quanto può pendere rispetto allo schermo una superficie per contare ancora come rivolta
// dritta alla camera (tangente dell'angolo).
uniform float facing_slack = 0.0;

// Fra due pixel vicini, di tanto deve cambiare la distanza dall'occhio perché siano due cose
// staccate (unità). Più è piccolo, più la sagoma si buca; più è grande, più prendono la tinta le
// punte di un pixel di chi ha la pietra subito dietro. Pixel di sagoma persi attorno a tutte le
// rocce, nella vista da vicino (giro largo, 1113228 pixel / giro fitto, 8956963):
//   0,35: 1 / 5      0,2: 1 / 21     0,18: 1 / 41    0,15: 4 / 50
//   0,14: 42 / 53    0,13: 85 / 55   0,12: 142 / 65  0,1: 217 / 169
// (dalla vista classica e da 26 di distanza: 0 a ogni valore). Con 0,2 resta un posto noto in cui
// una punta prende 1 o 2 pixel, in 4 pose su 194: con 0,15 sparirebbero, al prezzo dei buchi qui
// sopra.
uniform float tip_jump = 0.2;

// Una quota della tabella, fra 0 e 1.
float table_point(sampler2D table, ivec2 at) {
	vec2 bytes = floor(texelFetch(table, at, 0).rg * 255.0 + 0.5);
	return (bytes.x * 256.0 + bytes.y) / 65535.0;
}

// La quota di una tabella in un punto (x, z), fra 0 e 1, mediata fra le quattro vicine; fuori
// dalla mappa vale il bordo più vicino.
float table_at(sampler2D table, vec2 p) {
	ivec2 last = textureSize(table, 0) - 1;
	vec2 at = clamp((p - roof_origin) / roof_cell, vec2(0.0), vec2(last));
	ivec2 from = ivec2(at);
	ivec2 to = min(from + 1, last);
	vec2 share = at - vec2(from);
	return mix(mix(table_point(table, from), table_point(table, ivec2(to.x, from.y)), share.x),
			mix(table_point(table, ivec2(from.x, to.y)), table_point(table, to), share.x), share.y);
}

// La quota del tetto, come MapShape.roof_at, e quella del terreno, come MapShape.height_at.
float roof_at(vec2 p) {
	return mix(roof_range.x, roof_range.y, table_at(roof_map, p));
}

float ground_at(vec2 p) {
	return mix(ground_range.x, ground_range.y, table_at(ground_map, p));
}

// Vero se un punto sta sotto il terreno: è sepolto, non coperto.
bool is_buried(vec3 at) {
	return at.y < ground_at(at.xz);
}

// Vero se camminando da `point` verso `eye` il tetto supera la linea. Si guarda fino
// all'occhio: un punto ogni mezza cella, più radi se l'occhio è così lontano che
// cover_samples non bastano. Sopra la cima più alta non c'è più niente da cercare.
bool map_covers(vec3 point, vec3 eye) {
	vec3 way = eye - point;
	int steps = clamp(int(ceil(length(way.xz) / (roof_cell * 0.5))), 1, cover_samples);
	for (int i = 0; i < steps; i++) {
		vec3 at = point + way * (float(i) / float(steps));
		if (at.y > roof_range.y) {
			return false;
		}
		if (roof_at(at.xz) > at.y) {
			return true;
		}
	}
	return false;
}

// Il punto del mondo già disegnato in un pixel, dalla profondità letta lì. Nel renderer di
// questo gioco (gl_compatibility) la profondità della scena va da 0 a 1 e quella delle
// matrici da -1 a 1; negli altri è la stessa.
vec3 drawn_at(float depth, vec2 uv, mat4 inv_projection, mat4 inv_view) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, depth);
#endif
	vec4 seen = inv_projection * vec4(ndc, 1.0);
	return (inv_view * vec4(seen.xyz / seen.w, 1.0)).xyz;
}

// Vero se un punto disegnato può essere la mappa: terreno e pietre non stanno mai sopra il
// tetto. Una figura in piedi sì, tranne una striscia ai piedi alta map_slack e ciò che si
// sporge a meno di una cella da una pietra, dove la tabella è più larga (vedi faces_eye).
bool is_map(vec3 at) {
	return at.y <= roof_at(at.xz) + map_slack;
}

// Vero se ciò che è disegnato in un pixel è un riquadro rivolto alla camera, com'è ogni
// sprite del gioco: la sua distanza lungo lo sguardo non cambia né di fianco né in alto o in
// basso. Una pietra pende quasi sempre in almeno uno dei due versi. `here` è la distanza nel
// pixel, `around` quelle dei vicini, sinistra e destra, sotto e sopra (basta uno per verso:
// vicino al bordo di uno sprite l'altro è già fuori), `reach` quanto distano da lui nel mondo, `grain` l'arrotondamento delle
// distanze.
bool faces_eye(float here, vec4 around, float reach, float grain) {
	vec4 off = abs(around - here);
	float most = reach * facing_slack + grain;
	return min(off.x, off.y) <= most && min(off.z, off.w) <= most;
}

// Vero per una punta di sprite troppo stretta per faces_eye: ognuno dei quattro pixel accanto
// (`beside`, a `reach` nel mondo) o sta alla stessa distanza o è già un'altra cosa, un salto; e
// un salto c'è entro i vicini più lontani (`around`). Su una pietra che pende un vicino almeno
// è un poco più in là, senza salto.
bool is_tip(float here, vec4 beside, vec4 around, float reach, float grain) {
	vec4 off = abs(beside - here);
	float most = reach * facing_slack + grain;
	bool alone = (off.x <= most || off.x >= tip_jump) && (off.y <= most || off.y >= tip_jump)
			&& (off.z <= most || off.z >= tip_jump) && (off.w <= most || off.w >= tip_jump);
	return alone && any(greaterThanEqual(abs(around - here), vec4(tip_jump)));
}
