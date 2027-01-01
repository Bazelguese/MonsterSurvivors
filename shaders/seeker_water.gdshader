shader_type spatial;
render_mode unshaded, cull_back;
// L'acqua nera del Cercatore: gocce a facce piatte, quasi nere, che luccicano come una cosa bagnata. Al buio si legge dai riflessi:
// una faccia che guarda la luna si accende di colpo, e il bordo prende il viola del cielo. Il colore arriva da ogni copia.

uniform vec3 moon_direction = vec3(-0.6, 0.75, 0.45);
uniform vec3 gleam = vec3(0.62, 0.66, 0.95);
uniform vec3 edge = vec3(0.26, 0.20, 0.50);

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
	ALBEDO = tint.rgb + gleam * step(0.90, shine) + gleam * 0.35 * step(0.78, shine) + edge * step(0.62, side);
}
