shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
uniform vec3 low : source_color; uniform vec3 mid : source_color; uniform vec3 high : source_color;
uniform vec3 cloud : source_color; uniform float stars = 0.0; uniform vec3 moon_way = vec3(0.0); uniform float cover = 0.5;
varying vec3 d;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 97.0); }
float v(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { d = VERTEX; }
void fragment() {
	vec3 w = normalize(d);
	float y = max(w.y, 0.0);
	vec3 c = mix(low, mid, smoothstep(0.0, 0.28, y)); c = mix(c, high, smoothstep(0.25, 0.8, y));
	vec2 p = w.xz / (y + 0.28) * 2.2;
	float n = v(p) * 0.5 + v(p * 2.3 + 4.0) * 0.3 + v(p * 5.1) * 0.2;
	c = mix(c, cloud, smoothstep(cover, cover + 0.25, n) * 0.75);
	if (stars > 0.0) { vec2 s = floor(vec2(atan(w.x, w.z) * 160.0, w.y * 160.0)); if (h(s) > 0.994) c += vec3(0.6, 0.65, 0.6) * stars * h(s + 5.0) * (1.0 - smoothstep(cover, cover + 0.2, n)); }
	if (dot(moon_way, moon_way) > 0.0) { float m = dot(w, normalize(moon_way)); c = mix(c, vec3(1.0, 0.93, 0.74), smoothstep(0.9925, 0.9935, m) * 0.95); c += vec3(0.30, 0.28, 0.2) * pow(max(m, 0.0), 60.0); }
	ALBEDO = c;
}
