// Se fra un punto e l'occhio c'è la mappa (docs/PIANO_CANYON.md, passo K3b): terreno o
// rocce, mai una figura. I numeri li mette FigureSilhouette.make, dalla stessa tabella che
// usano i sistemi (MapShape.roof_at).
// Il tetto della mappa: rosso = byte alto, verde = byte basso, fra roof_range.x e
// roof_range.y. Due byte non si possono sfumare dalla scheda: si legge punto per punto.
uniform sampler2D roof_map : filter_nearest, repeat_disable;
uniform vec2 roof_range = vec2(0.0, 1.0);
// Da dove comincia la tabella (x, z), e il lato di una cella.
uniform vec2 roof_origin = vec2(0.0);
uniform float roof_cell = 1.0;
// Quanti punti si guardano al massimo fra la figura e l'occhio.
uniform int cover_samples = 1;

float roof_point(ivec2 at) {
	vec2 bytes = floor(texelFetch(roof_map, at, 0).rg * 255.0 + 0.5);
	return mix(roof_range.x, roof_range.y, (bytes.x * 256.0 + bytes.y) / 65535.0);
}

// La quota del tetto in un punto (x, z), mediata fra le quattro vicine; fuori dalla mappa
// vale il bordo più vicino. Come MapShape.roof_at.
float roof_at(vec2 p) {
	ivec2 last = textureSize(roof_map, 0) - 1;
	vec2 at = clamp((p - roof_origin) / roof_cell, vec2(0.0), vec2(last));
	ivec2 from = ivec2(at);
	ivec2 to = min(from + 1, last);
	vec2 share = at - vec2(from);
	return mix(mix(roof_point(from), roof_point(ivec2(to.x, from.y)), share.x),
			mix(roof_point(ivec2(from.x, to.y)), roof_point(to), share.x), share.y);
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
