shader_type spatial;
render_mode cull_back, specular_disabled, diffuse_lambert;
// La conca dell'hub: roccia, prato, mattoni, dipinti a quadretti secondo il posto nel mondo.
uniform int kind = 0;
uniform vec3 tint : source_color = vec3(1.0);
uniform float glow = 0.0;
uniform float grain = 26.0;
varying vec3 wp;
varying vec3 wn;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 97.0); }
float v(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { return v(p) * 0.5 + v(p * 2.1 + 7.0) * 0.28 + v(p * 4.3 + 3.0) * 0.22; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
vec3 pick(vec3 a, vec3 b, vec3 c, float t) { return t < 0.38 ? a : (t < 0.62 ? b : c); }
void fragment() {
	vec3 n = normalize(wn);
	vec3 a = abs(n);
	vec2 p = a.y > max(a.x, a.z) ? wp.xz : (a.x > a.z ? wp.zy : wp.xy);
	vec2 q = floor(p * grain) / grain;
	float dz = (h(floor(p * grain)) - 0.5) * 0.10;
	float f = fbm(q * 0.9) + dz;
	vec3 c = tint;
	float rough = 0.0;
	if (kind == 0) { // roccia, con l'erba dove è piana
		float strata = v(vec2(q.x * 0.35, q.y * 2.4));
		c = pick(vec3(0.17, 0.165, 0.15), vec3(0.27, 0.255, 0.22), vec3(0.37, 0.345, 0.29), f * 0.6 + strata * 0.45);
		float wet = smoothstep(4.5, 1.5, length(wp.xz - vec2(0.0, -14.5)));
		c *= mix(1.0, 0.6, wet);
		float g = smoothstep(0.52, 0.66, n.y + dz * 0.8 + (f - 0.5) * 0.35);
		vec3 grass = pick(vec3(0.10, 0.19, 0.065), vec3(0.165, 0.275, 0.085), vec3(0.27, 0.37, 0.12), f);
		c = mix(c, grass, step(0.5, g));
		if (g < 0.5 && f + strata * 0.3 > 0.80 && n.y > 0.0) c = vec3(0.14, 0.21, 0.09);
	} else if (kind == 1) { // prato
		float big = fbm(q * 0.22 + 4.0);
		c = pick(vec3(0.095, 0.19, 0.06), vec3(0.155, 0.27, 0.08), vec3(0.24, 0.35, 0.11), f * 0.6 + big * 0.42);
		float path = abs(wp.x - sin(wp.z * 0.35) * 0.7 - 0.2 * (wp.z - 8.0) * 0.25);
		float worn = step(path + (f - 0.5) * 1.3, 0.75) * step(6.6, wp.z);
		c = mix(c, pick(vec3(0.20, 0.16, 0.10), vec3(0.28, 0.225, 0.14), vec3(0.36, 0.295, 0.19), f), worn);
		float shore = wp.y + (f - 0.5) * 0.16;
		if (shore < 0.03) c = pick(vec3(0.24, 0.215, 0.15), vec3(0.34, 0.30, 0.21), vec3(0.42, 0.38, 0.27), f);
	} else if (kind == 2 || kind == 9) { // mattoni (9 = gialli da cortile)
		vec2 b = p * vec2(3.6, 9.5); float row = floor(b.y); b.x += mod(row, 2.0) * 0.5;
		vec2 id = vec2(floor(b.x), row); vec2 e = fract(b);
		float r = h(id + 3.0);
		vec3 lo = kind == 2 ? vec3(0.13, 0.062, 0.045) : vec3(0.15, 0.125, 0.06);
		vec3 hi = kind == 2 ? vec3(0.26, 0.115, 0.075) : vec3(0.36, 0.30, 0.15);
		c = mix(lo, hi, r * 0.75 + f * 0.3);
		if (e.x < 0.09 || e.y < 0.16) c = kind == 2 ? vec3(0.075, 0.06, 0.05) : vec3(0.07, 0.06, 0.035);
		float grime = fbm(vec2(q.x * 1.6, q.y * 0.35) + 9.0);
		c *= mix(1.0, 0.30, smoothstep(0.46, 0.66, grime));
	} else if (kind == 3) { // lamiera ondulata arrugginita
		float wave = sin(p.x * 26.0) * 0.5 + 0.5;
		float rust = fbm(vec2(q.x * 2.4, q.y * 0.8) + 2.0);
		c = mix(vec3(0.20, 0.215, 0.205), vec3(0.34, 0.15, 0.055), smoothstep(0.42, 0.56, rust));
		c = mix(c, vec3(0.13, 0.05, 0.028), smoothstep(0.6, 0.72, rust));
		c *= 0.55 + 0.6 * step(0.4, wave) ;
	} else if (kind == 4) { // piastrelle sporche di ruggine, da corridoio
		vec2 b = p * vec2(2.1, 6.2); b.x += mod(floor(b.y), 2.0) * 0.5; vec2 e = fract(b);
		float rust = fbm(vec2(q.x * 1.3, q.y * 0.55) + 21.0) + (h(floor(b)) - 0.5) * 0.22 + dz;
		c = mix(vec3(0.52, 0.48, 0.38), vec3(0.36, 0.30, 0.21), f);
		c = mix(c, vec3(0.36, 0.165, 0.06), smoothstep(0.46, 0.54, rust));
		c = mix(c, vec3(0.135, 0.062, 0.035), smoothstep(0.57, 0.66, rust));
		if (e.x < 0.035 || e.y < 0.10) c = vec3(0.06, 0.035, 0.025);
	} else if (kind == 5) { // cemento
		c = mix(vec3(0.13, 0.13, 0.115), vec3(0.27, 0.265, 0.235), f);
		if (fbm(q * 2.2 + 30.0) > 0.66) c *= 0.55;
	} else if (kind == 6) { // legno
		float plank = floor(p.x * 4.0); c = mix(vec3(0.13, 0.08, 0.045), vec3(0.30, 0.20, 0.115), h(vec2(plank, 2.0)) * 0.6 + v(vec2(q.x * 9.0, q.y * 1.3)) * 0.45);
		if (fract(p.x * 4.0) < 0.07) c *= 0.3;
	} else if (kind == 7) { // porta dipinta
		c = tint * (0.72 + 0.45 * f);
		if (fbm(q * 3.0 + 12.0) > 0.68) c = vec3(0.12, 0.075, 0.045);
	} else if (kind == 8) { // luce propria
		c = tint;
	} else if (kind == 10) { // ferro
		c = mix(vec3(0.075, 0.07, 0.065), vec3(0.24, 0.12, 0.065), smoothstep(0.45, 0.65, f));
	} else if (kind == 11) { // pavimento di mattonelle
		vec2 b = p * 2.0; vec2 e = fract(b); float r = h(floor(b));
		c = mix(vec3(0.10, 0.10, 0.085), vec3(0.24, 0.23, 0.185), r * 0.55 + f * 0.45);
		if (e.x < 0.05 || e.y < 0.05) c = vec3(0.035);
		if (fbm(q * 0.8 + 50.0) > 0.6) c = mix(c, vec3(0.13, 0.075, 0.04), 0.6);
	} else if (kind == 12) { // terra nuda, sabbia, neve: il colore è suo
		c = tint * (0.68 + 0.55 * step(0.45, f) * 0.6 + 0.3 * f);
	} else if (kind == 13) { // vetro acceso: luce che non è uguale dappertutto
		c = tint * (0.55 + 0.75 * smoothstep(0.2, 0.8, v(q * 2.2 + 5.0)));
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = c * glow;
}
