shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// La sciarpa tesa di "Al guinzaglio" (LeashCloth): toni netti nel colore della vertice, la trama a quadretti di una
// stoffa vera, e i capi che si disfano a quadretti quando nessuno la tiene più.

// Quanto è sparita (0-1).
uniform float gone = 0.0;

const float WEAVE = 34.0;

varying vec3 tone;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	tone = COLOR.rgb;
}

void fragment() {
	vec2 cell = floor(UV * WEAVE);
	if (dice(cell + 7.0) < gone) {
		discard;
	}
	float grain = dice(cell) * 0.35 + dice(floor(cell / vec2(9.0, 1.0))) * 0.45;
	ALBEDO = pow(tone, vec3(2.2)) * (0.72 + 0.6 * grain);
}
