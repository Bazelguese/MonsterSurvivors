shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/duel_noise.gdshaderinc"
// Le sagome del lago delle domande: monti e albero. Un colore in basso e uno in alto, e per l'albero un
// filo di luce dalla parte della luna.

uniform vec3 low = vec3(0.0);
uniform vec3 top = vec3(0.0);
uniform float tall = 1.0;
uniform vec3 rim = vec3(0.0);
uniform vec3 moon = vec3(0.0, 0.2, -1.0);
uniform float dim = 1.0;

varying float height;

void vertex() {
	height = VERTEX.y / tall;
}

void fragment() {
	// Il tronco a un palmo dalla camera si sfalda invece di riempire lo schermo.
	if (length(VERTEX) < 0.6 + 0.9 * grain(floor(FRAGCOORD.xy))) {
		discard;
	}
	vec3 n = normalize(NORMAL);
	float edge = pow(1.0 - abs(n.z), 2.0);
	float facing = clamp(dot(n, normalize((VIEW_MATRIX * vec4(moon, 0.0)).xyz)) * 1.5 + 0.5, 0.0, 1.0);
	ALBEDO = (mix(low, top, clamp(height, 0.0, 1.0)) + rim * edge * facing) * dim;
}
