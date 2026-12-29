shader_type canvas_item;
render_mode unshaded;
// Lo smalto: i pezzi dell'interfaccia di gioco, scolpiti a pixel grossi (scripts/ui/enamel_sheet.gd).
// Ogni pezzo è una riga di "shapes" (che cos'è, tavolozze, misure, fino a 12 vertici) e un rettangolo
// che lo contiene: qui si decide, per ogni quadretto da "grid" pixel, di che colore è.

uniform highp sampler2D shapes : filter_nearest, repeat_disable;
uniform sampler2D palettes : filter_nearest, repeat_disable;
uniform float grid = 3.0;

const int FLAT = 0;
const int PLATE = 1;
const int GEM = 2;
const int RAYS = 3;
const int CLOTH = 4;
const int FIRST_POINT = 4;

varying vec2 at;
varying flat int row;

void vertex() {
	at = VERTEX;
	row = int(UV.x + 0.5);
}

vec4 part(int which, int k) {
	return texelFetch(shapes, ivec2(k, which), 0);
}

vec3 tone(int palette, int k) {
	return texelFetch(palettes, ivec2(clamp(k, 0, 4), palette), 0).rgb;
}

// Il retino: una soglia da 0 a 1 per ogni quadretto, a gruppi di quattro per quattro.
float dither(ivec2 cell) {
	int x = cell.x & 3;
	int y = cell.y & 3;
	int fine = ((x ^ y) & 1) * 2 + (y & 1);
	int wide = (((x >> 1) ^ (y >> 1)) & 1) * 2 + ((y >> 1) & 1);
	return float(fine * 4 + wide) / 16.0;
}

float grain(vec2 cell, float seed) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233)) + seed * 7.13) * 43758.5453);
}

float noise(vec2 where, float seed) {
	vec2 base = floor(where);
	vec2 f = fract(where);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(base, seed), grain(base + vec2(1.0, 0.0), seed), f.x),
			mix(grain(base + vec2(0.0, 1.0), seed), grain(base + vec2(1.0, 1.0), seed), f.x), f.y);
}

// Bande nette: luce in alto, corpo, ombra in basso; il retino solo ai passaggi.
int band(float down, float dots) {
	float v = down < 0.10 ? 2.0 : down < 0.27 ? 3.3 : down < 0.35 ? 2.85 : down < 0.56 ? 2.35 : down < 0.68 ? 2.05 : down < 0.86 ? 1.7 : 1.05;
	return int(floor(v + dots));
}

void fragment() {
	vec4 tint = COLOR;
	vec4 head = part(row, 0);
	vec4 much = part(row, 1);
	vec4 axis = part(row, 2);
	vec4 size = part(row, 3);
	ivec2 cell = ivec2(floor(at / grid));
	vec2 p = (vec2(cell) + 0.5) * grid;
	int kind = int(head.x + 0.5);
	int count = int(head.y + 0.5);
	// Dentro il pezzo? E quanto si è lontani dal suo bordo, e da che parte guarda il bordo.
	bool inside = false;
	float near = 1e9;
	vec2 out_to = vec2(0.0);
	vec4 pair = part(row, FIRST_POINT + (count - 1) / 2);
	vec2 a = ((count - 1) & 1) == 0 ? pair.xy : pair.zw;
	for (int k = 0; k < count; k++) {
		if ((k & 1) == 0) {
			pair = part(row, FIRST_POINT + k / 2);
		}
		vec2 b = (k & 1) == 0 ? pair.xy : pair.zw;
		if ((a.y > p.y) != (b.y > p.y) && p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x) {
			inside = !inside;
		}
		if (kind != FLAT) {
			vec2 e = b - a;
			float long = max(dot(e, e), 0.0001);
			vec2 away = p - a - e * clamp(dot(p - a, e) / long, 0.0, 1.0);
			float d = dot(away, away);
			if (d < near) {
				near = d;
				out_to = vec2(e.y, -e.x) / sqrt(long);
			}
		}
		a = b;
	}
	if (!inside) {
		discard;
	}
	vec3 color = axis.rgb;
	if (kind != FLAT) {
		near = sqrt(near) / grid;
		float dots = dither(cell);
		int body = int(head.z + 0.5);
		int frame = int(head.w + 0.5);
		int back = int(much.x + 0.5);
		float light = -(out_to.x * 0.5 + out_to.y * 0.86);
		if (kind == RAYS) {
			// Raggi del colore dentro un bordo di carta.
			vec2 from = p - axis.xy;
			bool odd = mod(floor((atan(from.y, from.x) + size.z) / (PI / 9.0)), 2.0) > 0.5;
			float far = length(from) / size.y + dots * 0.5;
			color = near < size.x ? tone(frame, 4) : tone(body, far > 1.25 ? (odd ? 2 : 3) : far > 0.75 ? (odd ? 1 : 2) : (odd ? 0 : 1));
		} else if (kind == CLOTH) {
			color = tone(body, min(int(noise(vec2(cell) / vec2(6.0, 5.0), size.z) * 2.2 + dots * 0.9), 3));
		} else if (near < size.x) {
			// La cornice: un filo scuro, il ferro che prende la luce, lo spigolo che scende dentro.
			float v = 0.0;
			if (near >= 0.7) {
				v = 0.56 + light * 0.45;
				if (kind == PLATE) {
					bool step_down = near > size.x - 1.15;
					v = step_down ? (light > 0.0 ? 0.12 : 0.62) : v + (noise(vec2(float(cell.x) / 5.0 + float(cell.y) / 3.0, float(cell.y) / 2.0), size.z) - 0.5) * 0.2;
				}
				v = max(v, 0.2);
			}
			color = tone(frame, int(floor(clamp(v, 0.0, 1.0) * 4.0 + 0.5)));
		} else if (kind == GEM) {
			vec2 from = p - axis.xy;
			bool left = from.x < 0.0;
			int face = from.y < 0.0 ? (left ? 4 : 3) : (left ? 2 : 1);
			bool full = 0.5 - from.y / (2.0 * axis.z) <= much.y + 0.001;
			color = full ? tone(body, face) : tone(back, from.y < 0.0 ? (left ? 3 : 2) : 1);
		} else {
			vec2 along = axis.zw - axis.xy;
			float long = length(along);
			along /= long;
			float u = dot(p - axis.xy, along);
			float down = dot(p - axis.xy, vec2(-along.y, along.x)) / size.y;
			float lean = (down - 0.5) * much.w * size.y;
			float edge = much.y * long - lean;
			if (u < edge) {
				color = tone(body, much.y < 1.0 && edge - u < grid * 1.6 ? 4 : band(down, dots));
			} else if (u < much.z * long - lean) {
				color = tone(body, 4);
			} else {
				color = tone(back, near < size.x + 1.2 && light > 0.0 ? 0 : (cell.x + cell.y) % 6 == 0 ? 2 : 1);
			}
		}
	}
	COLOR = vec4(color, 1.0) * tint;
}
