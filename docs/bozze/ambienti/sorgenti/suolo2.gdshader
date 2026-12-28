shader_type spatial;
render_mode specular_disabled, diffuse_lambert;
// Bozza: come suolo.gdshader, ma con due ambienti che si toccano (UV.y = quanto è canyon) e le pareti a strati. Toni a chiazze e quadretti come la brughiera,
// sentieri, un disegno per ambiente e ciò che sta in basso (acqua, lava, nuvole, ghiaccio). UV.x = quota vera.
uniform vec3 soil : source_color; uniform vec3 low : source_color; uniform vec3 high : source_color;
uniform vec3 path : source_color; uniform vec3 soil2 : source_color; uniform vec3 low2 : source_color; uniform vec3 high2 : source_color; uniform vec3 path2 : source_color; uniform vec3 band1 : source_color; uniform vec3 band2 : source_color; uniform vec3 band3 : source_color; uniform vec3 stone : source_color;
uniform vec4 roads[6]; uniform float road_wide = 1.5;
uniform int pattern = 0; // 0 erba, 1 onde di sabbia, 2 roccia spaccata, 3 neve, 4 limatura attorno al centro, 5 solchi, 6 macchie di luce
uniform vec3 mark : source_color; uniform float mark_glow = 0.0; uniform vec2 heart = vec2(0.0);
uniform float sea = -99.0; uniform int wet = 0; // 0 acqua, 1 lava, 2 nuvole, 3 ghiaccio
uniform vec3 deep : source_color; uniform vec3 shallow : source_color; uniform vec3 foam : source_color;
uniform float far_z = -999.0; uniform vec3 far_tint = vec3(1.0); // oltre questa linea comincia un'altra brughiera
varying vec2 zone; uniform float grid = 9.0; uniform float cliff = 0.78; varying float way;
varying vec3 wp; varying vec3 wn;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 97.0); }
float v(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return v(p) * 0.5 + v(p * 2.1 + 7.0) * 0.28 + v(p * 4.3 + 3.0) * 0.22; }
vec2 cells(vec2 p) { vec2 c = floor(p); float a = 9.0, b = 9.0, w = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 n = c + vec2(float(x), float(y));
		float d = distance(p, n + 0.12 + 0.76 * vec2(h(n + 0.5), h(n + 7.5))); if (d < a) { b = a; a = d; w = h(n + 3.5); } else { b = min(b, d); } }
	return vec2(b - a, w); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = NORMAL; zone = UV2; way = COLOR.r; }
void fragment() {
	vec2 q = floor(wp.xz * grid) / grid; float g = h(floor(wp.xz * grid)); float dz = (g - 0.5) * 0.10;
	float k = fbm(q * 0.16) + dz * 0.7; float fine = fbm(q * 0.8 + 20.0) + dz;
	bool dry = UV.y + (fbm(q * 0.55 + 31.0) - 0.5) * 0.9 + dz * 3.0 > 0.5; vec3 so = dry ? soil2 : soil, lo = dry ? low2 : low, hi = dry ? high2 : high;
	vec3 c = k < 0.42 ? so : (k < 0.56 ? lo : mix(lo, hi, 0.6)); if (k > 0.52 && fine > 0.57) c = hi; if (k < 0.5 && fine < 0.38) c = so * 0.82;
	vec3 e = vec3(0.0);
	if (!dry && (wp.z < far_z || zone.x > 0.5)) c *= far_tint;
	c *= 1.0 - 0.62 * smoothstep(0.35, 0.65, zone.y + (fbm(q * 0.4 + 12.0) - 0.5) * 0.7 + dz); // terra bruciata
	if (dry) { vec2 t = cells(q * 0.20 + v(q * 0.35) * 0.6); if (t.x < 0.035 + dz * 0.2) c *= 0.70; c *= 0.92 + 0.16 * step(0.5, v(q * vec2(0.3, 1.1))); }
	else { float t = v(vec2(q.x * 0.5 + v(q * 0.3) * 4.0, q.y * 3.4)); c *= 0.90 + 0.22 * step(0.55, t + dz); }
	for (int i = 0; i < 6; i++) { vec2 a = roads[i].xy, b = roads[i].zw - a; if (dot(b, b) < 0.01) continue;
		float d = distance(q, a + b * clamp(dot(q - a, b) / dot(b, b), 0.0, 1.0)) + (fbm(q * 0.7) - 0.5) * 2.0 + dz * 4.0; if (d < road_wide) { vec3 p = dry ? path2 : path; c = mix(p, p * 0.84, step(0.5, fine)); } }
	if (way < 0.99 && way + (fbm(q * 0.7) - 0.5) * 0.7 + dz < 0.5) { vec3 p = dry ? path2 : path * 1.25; c = mix(p, p * 0.84, step(0.5, fine)); } // sentieri del plastico
	if (normalize(wn).y < cliff + dz) { float y = wp.y + (v(q * 0.35) - 0.5) * 0.9; float t = v(vec2(floor(y * 2.6) * 7.3, 3.0)); c = t < 0.34 ? band1 : (t < 0.68 ? band2 : band3); c *= 0.86 + 0.24 * step(0.5, v(vec2((wp.x + wp.z) * 1.3, y * 1.2))); if (fract(y * 2.6) < 0.16) c *= 0.72; }
	float d = sea - UV.x + (fbm(q * 0.9) - 0.5) * 0.22 + dz * 0.4;
	if (d > 0.0) {
		float w = v(vec2(q.x * 0.6 + v(q * 0.4) * 2.0, q.y * 2.6)); e = vec3(0.0);
		if (wet == 0) { c = d < 0.10 ? foam : (d < 0.42 ? shallow : (d < 0.95 ? mix(shallow, deep, 0.6) : deep)); if (d > 0.14 && abs(w - 0.5) < 0.022 && (d < 6.0 || fbm(q * 0.05) > 0.60)) c = mix(c, foam, 0.55); if (d > 6.0) c *= 0.80 + 0.22 * step(0.5, fbm(q * vec2(0.03, 0.07))); // mare aperto
			if (d > 0.5 && abs(d - 0.72) < 0.03) c = mix(c, foam, 0.35); }
		else if (wet == 1) { float s = cells(q * 0.55 + vec2(0.0, v(q * 0.3))).x; c = d < 0.12 ? soil * 0.5 : (s < 0.16 || d < 0.3 ? foam : (s < 0.32 ? shallow : deep)); e = c * (d < 0.12 ? 0.0 : 0.9); }
		else if (wet == 2) { float s = fbm(q * 0.10); c = s < 0.42 ? deep : (s < 0.55 ? shallow : foam); }
		else { float s = cells(q * 0.23 + v(q * 0.3) * 0.7).x; c = d < 0.12 ? foam : mix(shallow, deep, smoothstep(0.2, 1.0, d)); c *= 0.94 + 0.12 * step(0.5, w); if (s < 0.022) c = foam; if (fbm(q * 0.3 + 50.0) > 0.60) c = mix(c, foam, 0.65); }
	}
	ALBEDO = c; EMISSION = e; ROUGHNESS = 1.0;
}
