shader_type spatial;
render_mode specular_disabled, diffuse_lambert;
// Bozza: la terra di una mappa vista dalla telecamera del gioco. Toni a chiazze e quadretti come la brughiera,
// sentieri, un disegno per ambiente e ciò che sta in basso (acqua, lava, nuvole, ghiaccio). UV.x = quota vera.
uniform vec3 soil : source_color; uniform vec3 low : source_color; uniform vec3 high : source_color;
uniform vec3 path : source_color; uniform vec3 stone : source_color;
uniform vec4 roads[6]; uniform float road_wide = 1.5;
uniform int pattern = 0; // 0 erba, 1 onde di sabbia, 2 roccia spaccata, 3 neve, 4 limatura attorno al centro, 5 solchi, 6 macchie di luce
uniform vec3 mark : source_color; uniform float mark_glow = 0.0; uniform vec2 heart = vec2(0.0);
uniform float sea = -99.0; uniform int wet = 0; // 0 acqua, 1 lava, 2 nuvole, 3 ghiaccio
uniform vec3 deep : source_color; uniform vec3 shallow : source_color; uniform vec3 foam : source_color;
varying vec3 wp; varying vec3 wn;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 97.0); }
float v(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return v(p) * 0.5 + v(p * 2.1 + 7.0) * 0.28 + v(p * 4.3 + 3.0) * 0.22; }
vec2 cells(vec2 p) { vec2 c = floor(p); float a = 9.0, b = 9.0, w = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 n = c + vec2(float(x), float(y));
		float d = distance(p, n + 0.12 + 0.76 * vec2(h(n + 0.5), h(n + 7.5))); if (d < a) { b = a; a = d; w = h(n + 3.5); } else { b = min(b, d); } }
	return vec2(b - a, w); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; }
void fragment() {
	vec2 q = floor(wp.xz * 9.0) / 9.0; float g = h(floor(wp.xz * 9.0)); float dz = (g - 0.5) * 0.10;
	float k = fbm(q * 0.16) + dz * 0.7; float fine = fbm(q * 0.8 + 20.0) + dz;
	vec3 c = k < 0.42 ? soil : (k < 0.56 ? low : mix(low, high, 0.6)); if (k > 0.52 && fine > 0.57) c = high; if (k < 0.5 && fine < 0.38) c = soil * 0.82;
	vec3 e = vec3(0.0);
	if (pattern == 0) { float s = v(vec2(q.x * 0.5 + v(q * 0.3) * 4.0, q.y * 3.4)); c *= 0.90 + 0.22 * step(0.55, s + dz); }
	else if (pattern == 1) { float s = sin(q.y * 4.2 + fbm(q * 0.22) * 16.0 + q.x * 0.5); c = mix(c, s > 0.0 ? high : low, smoothstep(0.55, 0.9, abs(s)) * 0.45); }
	else if (pattern == 2) { vec2 s = cells(q * 0.42 + v(q * 0.6) * 0.5); c *= 0.80 + 0.34 * s.y; if (s.x < 0.075 + dz * 0.3) { c = mix(c, mark, 0.75); e = mark * mark_glow * step(0.42, v(q * 0.12 + 4.0)); } }
	else if (pattern == 3) { float s = v(vec2(q.x * 0.35 + q.y * 0.2, q.y * 1.3)); c = mix(c, low, step(0.62, s + dz) * 0.7); if (g > 0.993) c = vec3(1.0); }
	else if (pattern == 4) { vec2 d = q - heart; float s = sin(atan(d.y, d.x) * 78.0 + fbm(q * 0.3) * 9.0); float r = sin(length(d) * 1.3 + fbm(q * 0.25) * 5.0); c = mix(c, mark, step(0.72, s) * 0.55); c *= 0.88 + 0.2 * step(0.0, r); }
	else if (pattern == 5) { float s = sin(q.x * 5.2 + sin(q.y * 0.15) * 2.0); c = mix(c, soil * 0.75, step(0.35, s) * 0.7); }
	else if (pattern == 6) { float s = v(q * 0.42 + 9.0) + v(q * 1.3) * 0.35 + dz; c = mix(c, mark, step(0.98, s) * 0.55 + step(1.08, s) * 0.3); }
	for (int i = 0; i < 6; i++) { vec2 a = roads[i].xy, b = roads[i].zw - a; if (dot(b, b) < 0.01) continue;
		float d = distance(q, a + b * clamp(dot(q - a, b) / dot(b, b), 0.0, 1.0)) + (fbm(q * 0.7) - 0.5) * 2.0 + dz * 4.0; if (d < road_wide) c = mix(path, path * 0.84, step(0.5, fine)); }
	if (wn.y < 0.80 + dz) { float s = v(vec2((wp.x + wp.z) * 0.4, floor(wp.y * 7.0) / 7.0 * 2.2)); c = stone * (s < 0.4 ? 0.72 : (s < 0.62 ? 1.0 : 1.25)); e = vec3(0.0); }
	float d = sea - UV.x + (fbm(q * 0.9) - 0.5) * 0.22 + dz * 0.4;
	if (d > 0.0) {
		float w = v(vec2(q.x * 0.6 + v(q * 0.4) * 2.0, q.y * 2.6)); e = vec3(0.0);
		if (wet == 0) { c = d < 0.10 ? foam : (d < 0.42 ? shallow : (d < 0.95 ? mix(shallow, deep, 0.6) : deep)); if (d > 0.14 && abs(w - 0.5) < 0.022) c = mix(c, foam, 0.55); if (d > 0.5 && abs(d - 0.72) < 0.03) c = mix(c, foam, 0.35); }
		else if (wet == 1) { float s = cells(q * 0.55 + vec2(0.0, v(q * 0.3))).x; c = d < 0.12 ? soil * 0.5 : (s < 0.16 || d < 0.3 ? foam : (s < 0.32 ? shallow : deep)); e = c * (d < 0.12 ? 0.0 : 0.9); }
		else if (wet == 2) { float s = fbm(q * 0.10); c = s < 0.42 ? deep : (s < 0.55 ? shallow : foam); }
		else { float s = cells(q * 0.23 + v(q * 0.3) * 0.7).x; c = d < 0.12 ? foam : mix(shallow, deep, smoothstep(0.2, 1.0, d)); c *= 0.94 + 0.12 * step(0.5, w); if (s < 0.022) c = foam; if (fbm(q * 0.3 + 50.0) > 0.60) c = mix(c, foam, 0.65); }
	}
	ALBEDO = c; EMISSION = e; ROUGHNESS = 1.0;
}
