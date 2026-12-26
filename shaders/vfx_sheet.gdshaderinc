// Riproduce un foglio di fotogrammi in pixel art fatto dal forno
// (tools/vfx_bake.py). Il foglio non contiene colori veri:
// - rosso: gradino della scala (0-7) per 16, più 128 se la scala è quella
//   neutra (fumo, polvere, pietra) o più 8 se è quella del fuoco vero,
//   invece di quella dell'elemento;
// - verde: luce da sommare sopra;
// - blu: quanto è coperto il pixel.
// Dato extra d'istanza: r = quale fotogramma, g = quale scala di colori
// (la riga dell'elemento), b = quanto si vede (1 = tutto). Sotto 1 i pixel
// non sfumano: cadono via secondo un disegno a scacchi. a = di quanto
// l'effetto va considerato più vicino alla camera, in unità (vedi vertex).
// I pixel coperti coprono lo sfondo; la luce si somma.

// Un foglio steso a terra (vfx_flat) si posa sul rilievo, punto per punto.
#ifdef ON_GROUND
#include "res://shaders/terrain.gdshaderinc"
#endif

uniform sampler2D sheet : filter_nearest, repeat_disable;
// Colonne e righe del foglio.
uniform vec2 grid = vec2(1.0);
// Larghezza e altezza di un fotogramma, in pixel.
uniform vec2 frame_px = vec2(1.0);
// Le scale: 8 colori per elemento, una riga dopo l'altra; poi quella neutra.
uniform vec3 ramps[72] : source_color;
uniform vec3 grey[8] : source_color;
uniform vec3 warm[8] : source_color;
uniform float brightness = 1.0;

const int STEPS = 8;
// Il gradino della scala con cui si colora la luce.
const int LIGHT_STEP = 5;
// Il disegno a scacchi con cui i pixel cadono via (soglie da 0 a 1).
const float BAYER[16] = float[16](0.03, 0.53, 0.16, 0.66, 0.78, 0.28, 0.91, 0.41, 0.22, 0.72, 0.09, 0.59, 0.97, 0.47, 0.84, 0.34);

varying vec3 play;

void vertex() {
	play = INSTANCE_CUSTOM.rgb;
	// Un effetto in piedi è un riquadro che passa per il suo punto d'appoggio:
	// la parte bassa (la metà vicina di un anello a terra) finirebbe sotto il
	// pavimento. Resta dove si vede, ma per decidere chi copre chi conta come
	// se stesse tutto all'altezza del suo bordo più vicino alla camera: così
	// il pavimento non lo taglia e un mostro che gli sta davanti lo copre.
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
#ifdef ON_GROUND
	if (terrain_size > 0.0) {
		seen += VIEW_MATRIX * vec4(0.0, ground_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz), 0.0, 0.0);
	}
#endif
	vec4 placed = PROJECTION_MATRIX * seen;
	// Mai oltre la camera, però: con lo sguardo quasi raso terra (il duello)
	// l'avvicinamento è lungo, e il disegno sparirebbe.
	float push = min(INSTANCE_CUSTOM.a, max(-seen.z - 1.0, 0.0));
	vec4 nearer = PROJECTION_MATRIX * vec4(seen.xy, seen.z + push, 1.0);
	placed.z = nearer.z / nearer.w * placed.w;
	POSITION = placed;
}

void fragment() {
	float index = floor(play.x + 0.5);
	vec2 cell = vec2(mod(index, grid.x), floor(index / grid.x));
	// Un filo dentro il bordo, per non prendere i pixel del fotogramma vicino.
	vec2 inside = clamp(UV, vec2(0.001), vec2(0.999));
	vec3 data = texture(sheet, (cell + inside) / grid).rgb;
	if (play.z < 1.0) {
		ivec2 pixel = ivec2(floor(inside * frame_px));
		if (play.z <= BAYER[(pixel.y & 3) * 4 + (pixel.x & 3)]) {
			discard;
		}
	}
	int value = int(data.r * 255.0 + 0.5);
	int step_index = (value & 127) / 16;
	int row = int(play.y + 0.5);
	vec3 color = value >= 128 ? grey[step_index] : ((value & 8) != 0 ? warm[step_index] : ramps[row * STEPS + step_index]);
	float cover = data.b;
	vec3 light = ramps[row * STEPS + LIGHT_STEP] * data.g * brightness * play.z;
	ALBEDO = color * cover + light;
	ALPHA = cover;
}
