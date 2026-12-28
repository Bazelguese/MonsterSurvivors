// Il segno a terra di un colpo in arrivo (GroundMark): un piano a quadretti posato sul
// rilievo; forma, interno e bordo li disegna il fragment coi numeri di un MarkLook.
// form: 0 cerchio, 1 striscia, 2 spicchio (li sceglie GroundMark).
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/terrain.gdshaderinc"
uniform float lift = 0.1;
uniform float clock = 0.0;  // secondi di gioco
uniform int form = 0;
uniform vec2 a = vec2(0.0);
uniform vec2 b = vec2(0.0);
uniform float size = 1.0;  // raggio, mezza larghezza, o gradi
uniform float hole = 0.0;  // lo spicchio è vuoto fin qui dalla punta
uniform float sweep = 0.0;  // e si carica girando da questa parte (0 = dalla punta in fuori)
uniform float share = 0.0;  // quanto è carico, 0-1
uniform int fill = 0;  // MarkLook.Fill
uniform int rim = 0;  // MarkLook.Rim
uniform vec3 hot : source_color = vec3(1.0);
uniform vec3 deep : source_color = vec3(0.0);
uniform vec2 rim_force = vec2(1.0);
uniform float rim_pulse = 0.0;
uniform float glow_width = 1.0;
uniform float crack_width = 0.05;
varying vec3 wp;

// Quanti puntini per unità, e quanto del suo posto ne riempie uno.
const float DOTS = 6.0;
const float DOT = 0.42;
const float PIXELS = 16.0;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float up = ground_at(wp.xz) + lift;
	VERTEX.y += up - wp.y;
	wp.y = up;
}

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec2 h22(vec2 p) { return vec2(h21(p), h21(p + 19.7)); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Quanto si è lontani dalla crepa più vicina: il confine fra due zolle.
float crack_at(vec2 x) {
	vec2 n = floor(x); vec2 f = fract(x);
	vec2 mg = vec2(0.0); vec2 mr = vec2(0.0); float near = 8.0;
	for (int j = -1; j <= 1; j++) { for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j));
		vec2 r = g + h22(n + g) - f;
		if (dot(r, r) < near) { near = dot(r, r); mr = r; mg = g; }
	} }
	near = 8.0;
	for (int j = -2; j <= 2; j++) { for (int i = -2; i <= 2; i++) {
		vec2 g = mg + vec2(float(i), float(j));
		vec2 r = g + h22(n + g) - f;
		if (dot(mr - r, mr - r) > 0.00001) { near = min(near, dot(0.5 * (mr + r), normalize(r - mr))); }
	} }
	return near;
}

// x: distanza dal bordo (sotto zero = dentro); y: a che punto della carica tocca qui (0-1).
vec2 shape_at(vec2 p) {
	if (form == 0) { float far = distance(p, a); return vec2(far - size, far / size); }
	vec2 way = normalize(b - a + vec2(0.0001, 0.0));
	vec2 q = vec2(dot(p - a, way), dot(p - a, vec2(-way.y, way.x)));
	float reach = distance(a, b);
	if (form == 1) { return vec2(max(abs(q.y) - size, max(-q.x, q.x - reach)), q.x / reach); }
	float half_angle = radians(size) * 0.5;
	float around = atan(q.y, q.x);
	float edge = max((abs(around) - half_angle) * length(q), max(length(q) - reach, hole - length(q)));
	return vec2(edge, sweep == 0.0 ? length(q) / reach : (around * sweep + half_angle) / (half_angle * 2.0));
}

float rim_at(vec2 p, float edge, float soft) {
	if (rim == 0) {
		// Nelle aree piccole la luce si stringe, se no le riempie.
		float wide = min(glow_width, (form == 2 ? distance(a, b) * 0.5 : size) * 0.7);
		return pow(clamp(1.0 + edge / wide, 0.0, 1.0), 2.6) * 0.9;
	}
	float wander = (vnoise(p * 1.9) - 0.5) * 0.16 + (vnoise(p * 5.3) - 0.5) * 0.07;
	float whole = smoothstep(0.3, 0.45, vnoise(p * 1.1 + 31.0));
	float wide = crack_width * whole * (0.6 + 0.8 * vnoise(p * 2.7 + 11.0));
	float line = smoothstep(wide + soft, max(wide - soft, 0.0), abs(edge + 0.13 + wander)) * step(0.004, wide);
	// Dove la linea si spezza resta un filo di luce: il limite si legge lo stesso.
	return max(line, smoothstep(0.6, 0.0, -edge) * (fill == 3 ? 0.55 : 0.3));
}

void fragment() {
	vec2 here = wp.xz;
	float edge = shape_at(here).x;
	float soft = max(fwidth(edge), 0.01);
	if (edge > soft) { discard; }
	vec2 grid = floor(here * DOTS);
	vec2 dot_shape = shape_at((grid + 0.5) / DOTS);
	vec2 in_dot = abs(fract(here * DOTS) - 0.5);
	float chance = h21(grid);
	float last = smoothstep(0.86, 1.0, share);
	float beat = 0.8 + 0.2 * sin(clock * mix(5.0, 24.0, share));
	vec3 color;
	float alpha;
	if (fill == 2) {
		float full = smoothstep(0.1, -0.1, dot_shape.y - share);
		color = mix(deep * 0.16, hot * 0.2, full);
		alpha = mix(0.2, 0.34, full) + step(chance, mix(0.12, 0.34, full)) * 0.24;
	} else if (fill == 3) {
		// L'ombra di qualcuno sopra: nera e piena dov'è già arrivata, coi margini che tremano; fuori un velo.
		float wobble = (vnoise(grid / DOTS * 0.9 + vec2(clock * 0.7, -clock * 0.5)) - 0.5) * 0.22;
		float cast = smoothstep(0.05, -0.05, dot_shape.y - share * 1.08 - wobble * (1.0 - last));
		color = vec3(0.004, 0.003, 0.008);
		alpha = mix(0.3 + step(chance, 0.18) * 0.2, 0.93, cast);
	} else {
		// Il buio si addensa vicino al bordo e dove la carica è già passata.
		float near = smoothstep(-2.6, 0.0, dot_shape.x);
		float many = mix(0.15 + near * 0.45, 0.73 + near * 0.27, smoothstep(0.12, -0.12, dot_shape.y - share));
		color = deep * 0.14;
		alpha = max(0.35, step(chance, many) * 0.73);
		float spot = step(max(in_dot.x, in_dot.y), DOT);
		float ember = step(chance, 0.52) * smoothstep(0.09, 0.0, abs(dot_shape.y - share)) * step(0.02, share) * spot;
		if (fill == 0) {
			vec2 p = (floor(here * PIXELS) + 0.5) / PIXELS;
			float crack = crack_at(p * 0.55 + vec2(vnoise(p * 1.3), vnoise(p * 1.3 + 9.0)) * 0.7);
			float open = smoothstep(0.0, 0.16, share - shape_at(p).y);
			float wide = 0.085 * open + 0.05 * last;
			float vein = smoothstep(wide, wide * 0.35, crack) * step(0.01, open);
			float glow = smoothstep(0.36, 0.0, crack) * open;
			color += mix(hot, deep * 3.0, 0.35) * glow * (0.22 + 0.4 * last) * beat;
			color = mix(color, mix(hot, vec3(1.0), smoothstep(wide * 0.5, 0.0, crack) * 0.28) * 1.15, vein);
			alpha = max(alpha, max(glow * 0.6, vein));
		} else {
			ember = max(ember, last * step(chance, 0.35) * spot * beat);
		}
		color = mix(color, hot * 1.4, ember);
		alpha = max(alpha, ember);
	}
	float lit = rim_at(here, edge, soft) * mix(rim_force.x, rim_force.y, last) * (1.0 - rim_pulse * (1.0 - beat));
	ALBEDO = mix(color, hot * 1.22, lit);
	ALPHA = clamp(max(alpha, lit), 0.0, 1.0) * smoothstep(soft, -soft, edge);
}
