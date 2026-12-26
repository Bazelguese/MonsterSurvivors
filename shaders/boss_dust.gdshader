shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
// La polvere in cui si disfa la massa dentro al boss in 3D quando è vinto: granelli quadrati che
// salgono e si spengono. Uno per copia del MultiMesh (BossDust); li muove tutti questo shader dal
// tempo che gli si dà, senza conti nel gioco. Numeri: data/config/boss_model.tres, "La sua fine".

// Da quanti secondi si disfa, e in quanti finisce di disfarsi (da lì non ne partono più).
uniform float age = -1.0;
uniform float pours = 1.5;
uniform float seconds = 1.5;
uniform float reach = 1.0;
uniform float size = 0.05;
uniform vec3 color : source_color = vec3(0.6, 0.3, 1.0);

varying flat float left;

float chance(float n) {
	return fract(sin(n * 78.233) * 43758.5453);
}

void vertex() {
	float id = float(INSTANCE_ID) + 1.0;
	float mine = age - chance(id) * pours;
	float share = mine / (seconds * (0.6 + 0.4 * chance(id + 0.3)));
	left = age < 0.0 || share < 0.0 || share > 1.0 ? 0.0 : 1.0 - share;
	float turn = chance(id + 0.7) * TAU + share * (chance(id + 0.1) - 0.5) * 2.5;
	float out_by = reach * (0.18 + 0.40 * chance(id + 0.5)) * (0.5 + 0.7 * share);
	vec3 at = vec3(cos(turn) * out_by, reach * (chance(id + 0.9) * 0.3 - 0.15 + share * (0.5 + 0.7 * chance(id + 0.2))), sin(turn) * out_by);
	vec3 world = MODEL_MATRIX[3].xyz + at;
	vec4 seen = VIEW_MATRIX * vec4(world, 1.0);
	seen.xy += VERTEX.xy * size * (0.5 + 0.8 * chance(id + 0.6)) * step(0.001, left);
	POSITION = PROJECTION_MATRIX * seen;
}

void fragment() {
	ALBEDO = color * (0.4 + 1.6 * left * left);
	ALPHA = smoothstep(0.0, 0.35, left);
}
