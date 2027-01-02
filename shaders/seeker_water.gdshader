shader_type spatial;
render_mode unshaded, cull_back;
// L'acqua nera del Cercatore: gocce a facce piatte, quasi nere, che luccicano come una cosa bagnata. Al buio si legge dai riflessi:
// una faccia che guarda la luna si accende di colpo, e il bordo prende il viola del cielo. Il colore arriva da ogni copia.

uniform vec3 moon_direction = vec3(-0.6, 0.75, 0.45);
uniform vec3 gleam = vec3(0.30, 0.33, 0.55);
uniform vec3 edge = vec3(0.16, 0.13, 0.34);

varying flat vec3 face;
varying flat vec4 tint;

void vertex() {
	face = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	tint = COLOR;
}

void fragment() {
	vec3 to_eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float shine = dot(face, normalize(normalize(moon_direction) + to_eye));
	float side = 1.0 - abs(dot(face, to_eye));
	ALBEDO = tint.rgb + gleam * step(0.95, shine) + gleam * 0.3 * step(0.84, shine) + edge * step(0.62, side);
}
