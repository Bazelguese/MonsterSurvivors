// I segni a terra delle cose speciali dei luoghi (prova sulla brughiera): dove sta per
// arrivare un colpo, e l'ombra della madre. Un piano a quadretti posato sul rilievo; la
// forma la disegna il fragment, a pixel come il terreno. form: 0 cerchio, 1 striscia,
// 2 spicchio, 3 ombra in volo.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/moor.gdshaderinc"
uniform int form = 0;
uniform vec2 a = vec2(0.0);
uniform vec2 b = vec2(0.0);
uniform float size = 1.0;
uniform float hole = 0.0;  // lo spicchio è vuoto fin qui dalla punta
uniform float sweep = 0.0;  // e si riempie girando da questa parte (0 = non si riempie)
uniform float share = 0.0;
uniform vec3 tint : source_color = vec3(1.0, 0.6, 0.2);
varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float up = ground_at(wp.xz) + 0.1;
	VERTEX.y += up - wp.y;
	wp.y = up;
}

void fragment() {
	vec2 p = (floor(wp.xz * 10.0) + 0.5) / 10.0;
	vec2 way = length(b - a) > 0.001 ? normalize(b - a) : vec2(1.0, 0.0);
	vec2 q = vec2(dot(p - a, way), dot(p - a, vec2(-way.y, way.x)));
	float edge;  // distanza dal bordo, sotto zero = dentro
	float filled;  // la parte già carica
	if (form == 0) {
		edge = length(q) - size;
		filled = length(q) - size * share;
	} else if (form == 1) {
		float far = distance(a, b);
		edge = abs(q.y) - size;
		edge = max(edge, max(-q.x, q.x - far));
		filled = q.x - far * share;
	} else if (form == 2) {
		float half_angle = radians(size) * 0.5;
		edge = max((abs(atan(q.y, q.x)) - half_angle) * length(q), length(q) - distance(a, b));
		edge = max(edge, hole - length(q));
		filled = sweep == 0.0 ? edge : (atan(q.y, q.x) * sweep + half_angle) - half_angle * 2.0 * share;
	} else {
		// Corpo, coda aperta e due ali che battono, tirate indietro sulle punte.
		float side = abs(q.y) / size;
		float beat = 0.9 + 0.1 * sin(clock * 7.0);
		float middle = 0.25 * size - side * side * size * 0.75;
		float chord = size * 0.42 * (1.0 - side / beat) + 0.25 * step(0.5, fract(side * 6.0));
		float wing = max(abs(q.x - middle) - chord, abs(q.y) - size * beat);
		float body = length(vec2(q.x * 0.42, q.y)) - size * 0.17;
		float tail = max(abs(q.y) - (-q.x - size * 0.4) * 0.6, max(q.x + size * 0.4, -q.x - size * 0.95));
		edge = min(min(wing, body), tail);
		ALBEDO = vec3(0.0, 0.0, 0.03);
		ALPHA = step(edge, 0.0) * 0.72;
	}
	if (form != 3) {
		float blink = 0.75 + 0.25 * sin(clock * mix(6.0, 22.0, share));
		float line = step(abs(edge + 0.12), 0.14);
		float hatch = step(0.62, fract((p.x + p.y) * 0.55 - clock * 0.6));
		float inside = step(edge, 0.0);
		ALBEDO = mix(tint, vec3(1.0), line * 0.45);
		ALPHA = max(line * 0.95 * blink, inside * (0.1 + 0.1 * hatch + 0.2 * step(filled, 0.0) * blink));
	}
	if (ALPHA < 0.01) { discard; }
}
