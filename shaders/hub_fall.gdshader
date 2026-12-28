shader_type spatial;
render_mode unshaded, cull_disabled;
// La cascata: due salti d'acqua che scendono, a quadretti.
uniform float shine = 1.0;
uniform float pace = 0.9;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1137)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 97.0); }
float v(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 q = floor(UV * vec2(64.0, 150.0)) / vec2(64.0, 150.0);
	float down = floor(TIME * pace * 12.0) / 12.0;
	float s = v(vec2(q.x * 26.0, q.y * 3.2 - down * 1.6)) * 0.55 + v(vec2(q.x * 60.0, q.y * 9.0 - down * 4.5)) * 0.45;
	float side = min(UV.x, 1.0 - UV.x);
	if (side < 0.10 * v(vec2(q.y * 14.0, step(0.5, UV.x) * 5.0))) discard;
	vec3 c = s < 0.36 ? vec3(0.22, 0.43, 0.43) : (s < 0.55 ? vec3(0.50, 0.71, 0.68) : vec3(0.86, 0.95, 0.90));
	c = mix(c, vec3(0.92, 0.97, 0.93), smoothstep(0.75, 1.0, UV.y) * 0.7);
	ALBEDO = c * shine;
}
