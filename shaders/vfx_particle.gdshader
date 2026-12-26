shader_type spatial;
// Le cose che volano degli effetti a volume (sistema VolumeEffects): ogni
// istanza è un riquadro girato verso la camera, disegnato qui a pixel grossi.
// Non sfumano: i pixel cadono via a scacchi, e scrivono la profondità, così
// mostri ed effetti si coprono a vicenda nel modo giusto.
// Colore d'istanza: r, g = larghezza e altezza del riquadro in pixel; a = quanto
// si vede (1 = tutta; sotto, i pixel cadono via a scacchi: effetti più sobri).
// Dato extra: r = che cosa è, g = riga della scala dell'elemento più 16 per
// quale scala (0 elemento, 1 neutra, 2 fuoco vero), b = quanta vita gli
// resta (da 1 a 0), a = gradino della scala.
render_mode unshaded, cull_disabled, shadows_disabled;

// Le quote delle cose che volano sono contate dal terreno sotto di loro.
#include "res://shaders/terrain.gdshaderinc"

uniform vec3 ramps[72] : source_color;
uniform vec3 grey[8] : source_color;
uniform vec3 warm[8] : source_color;

const int STEPS = 8;
const int SPARK = 0;
const int EMBER = 1;
const int FIRE = 2;
const int SMOKE = 3;
const int GRIT = 4;
const int STAR = 5;
const int DUST = 6;
const float BAYER[16] = float[16](0.03, 0.53, 0.16, 0.66, 0.78, 0.28, 0.91, 0.41, 0.22, 0.72, 0.09, 0.59, 0.97, 0.47, 0.84, 0.34);

varying vec4 info;
varying vec4 look;

void vertex() {
	info = COLOR;
	look = INSTANCE_CUSTOM;
	if (terrain_size > 0.0) {
		VERTEX += (inverse(MODEL_MATRIX) * vec4(0.0, ground_at(MODEL_MATRIX[3].xz), 0.0, 0.0)).xyz;
	}
}

void fragment() {
	vec2 dims = max(floor(info.xy + 0.5), vec2(1.0));
	vec2 cell = min(floor(UV * dims), dims - 1.0);
	// Coordinate in pixel dal centro del riquadro (y verso il basso).
	vec2 p = cell + 0.5 - dims * 0.5;
	int kind = int(look.r + 0.5);
	int packed = int(look.g + 0.5);
	int row = packed & 15;
	int ramp = packed >> 4;
	float left = look.b;
	float age = 1.0 - left;
	int step_index = int(look.a + 0.5);
	float alpha = 1.0;
	float radius = dims.x * 0.5;
	float away = length(p);
	if (kind == SPARK) {
		// Testa chiara, coda più scura.
		float along = (cell.x + 0.5) / dims.x;
		int head = left > 0.5 ? 7 : (left > 0.25 ? 6 : 5);
		step_index = head - int((1.0 - along) * 3.0);
		alpha = min(1.0, left * 3.0);
	} else if (kind == EMBER) {
		step_index = step_index - 4 + int(left * 3.9);
		alpha = min(1.0, left * 2.5);
	} else if (kind == FIRE) {
		// Una palla che si raffredda scendendo la scala: tre dischi, il più chiaro in alto a sinistra.
		if (away > radius) {
			discard;
		}
		float hot = 7.2 - age * 5.2;
		step_index = int(hot) - 2;
		if (length(p - vec2(-0.12, -0.18) * radius) < radius * 0.72) {
			step_index = int(hot) - 1;
		}
		if (length(p - vec2(-0.2, -0.28) * radius) < radius * 0.4) {
			step_index = int(hot);
		}
	} else if (kind == SMOKE || kind == DUST) {
		// Sbuffo morbido: più rado verso il bordo e man mano che invecchia.
		if (away > radius) {
			discard;
		}
		float thick = kind == SMOKE ? pow(min(1.0, left * 1.3), 1.5) * 0.8 : min(1.0, left * 1.8) * 0.75;
		alpha = thick * clamp((1.0 - away / radius) * 3.0, 0.0, 1.0);
		// Il fumo parte da un gradino scuro (con 7 nei dati; più alto = più chiaro, per la nebbia).
		step_index = kind == SMOKE ? step_index - 5 : 4;
		if (length(p - vec2(-0.15, -0.22) * radius) < radius * 0.7) {
			step_index += 1;
		}
		if (kind == SMOKE && length(p - vec2(-0.25, -0.38) * radius) < radius * 0.38) {
			step_index += 1;
		}
	} else if (kind == GRIT) {
		// Un sassolino: chiaro in alto a sinistra, in ombra sotto e a destra.
		if (dims.x >= 2.0) {
			if (cell.y >= dims.y - 1.0) {
				step_index -= 2;
			} else if (cell.x >= dims.x - 1.0) {
				step_index -= 1;
			}
			// Gli angoli smussati, per non essere un quadrato.
			if (dims.x >= 3.0 && (cell.x == 0.0 || cell.x == dims.x - 1.0) && (cell.y == 0.0 || cell.y == dims.y - 1.0)) {
				discard;
			}
		}
		alpha = min(1.0, left * 3.0);
	} else if (kind == STAR) {
		if (abs(p.x) > 0.6 && abs(p.y) > 0.6) {
			discard;
		}
		step_index = 7 - int(max(abs(p.x), abs(p.y)));
	}
	// Le cose di un pixel solo restano: diradate sparirebbero del tutto.
	if (dims.x * dims.y > 1.5) {
		alpha *= info.a;
	}
	if (alpha <= BAYER[(int(cell.y) & 3) * 4 + (int(cell.x) & 3)]) {
		discard;
	}
	step_index = clamp(step_index, 0, STEPS - 1);
	ALBEDO = ramp == 1 ? grey[step_index] : (ramp == 2 ? warm[step_index] : ramps[row * STEPS + step_index]);
}
