shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Una figura ritagliata nella carta, in piedi sul libro della mappa: il disegno, e attorno un filo di
// carta. I corrotti sono una sagoma scura con gli occhi rossi, che ogni tanto battono le palpebre.
uniform sampler2D art : source_color, filter_linear_mipmap;
// Il pezzo del foglio da mostrare: angolo e grandezza.
uniform vec4 cell = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec3 paper : source_color = vec3(0.5, 0.44, 0.36);
// Quanto è largo il filo di carta, in parti del disegno (0 = niente).
uniform float edge = 0.03;
uniform float shade = 1.0;
uniform float corrupted = 0.0;
uniform vec3 dark : source_color = vec3(0.10, 0.06, 0.13);
uniform vec3 eye_color : source_color = vec3(1.0, 0.13, 0.18);
// Gli occhi: dove (x, y) e quanto grandi (z).
uniform vec4 eyes[4];
uniform int eye_count = 0;
// Quanto si ingrandiscono, perché si vedano da lontano, e quanto almeno.
uniform float eye_grow = 1.6;
uniform float eye_least = 0.045;
// Il tempo del libro: quello vero, perché il gioco è fermo.
uniform float clock = 0.0;
varying float phase;
// Il foglio è più grande del disegno di tanto per lato, perché il filo di carta non sia tagliato (SPARE_EDGE di ZonesMapBook).
const float SPARE = 0.05;

float solid(vec2 at) {
	vec2 inside = step(vec2(0.0), at) * step(at, vec2(1.0));
	return texture(art, cell.xy + at * cell.zw).a * inside.x * inside.y;
}

void vertex() {
	phase = fract(MODEL_MATRIX[3].x * 7.31 + MODEL_MATRIX[3].z * 3.17);
	UV = (UV - 0.5) * (1.0 + 2.0 * SPARE) + 0.5;
	// Un respiro appena accennato: la carta sta in piedi da sola.
	VERTEX.x += sin(clock * 1.3 + phase * 6.28) * 0.012 * (1.0 - UV.y);
}

void fragment() {
	float body = solid(UV);
	float around = body;
	for (int k = 0; k < 12; k++) {
		float turn = float(k) * 0.5236;
		around = max(around, solid(UV + vec2(cos(turn), sin(turn)) * edge));
	}
	if (around < 0.5) {
		discard;
	}
	vec4 ink = texture(art, cell.xy + clamp(UV, vec2(0.0), vec2(1.0)) * cell.zw);
	vec3 figure = mix(ink.rgb, dark + ink.rgb * 0.05, corrupted);
	vec3 color = mix(paper, figure * shade, step(0.5, body));
	float lit = 0.0;
	float socket = 0.0;
	bool shut = fract(clock * 0.19 + phase) < 0.025;
	for (int k = 0; k < eye_count; k++) {
		float size = max(eyes[k].z * eye_grow, eye_least);
		float away = length(UV - eyes[k].xy);
		lit = max(lit, 1.0 - step(size, away));
		socket = max(socket, 1.0 - step(size * 1.45, away));
	}
	lit *= shut ? 0.0 : 1.0;
	color *= 1.0 - socket;
	ALBEDO = color;
	EMISSION = eye_color * lit;
	ROUGHNESS = 1.0;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.45));
}
