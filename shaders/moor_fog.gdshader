shader_type canvas_item;
// La nebbia della brughiera (evento "Nebbia"): un velo davanti alla camera. Per ogni punto dello
// schermo cerca quello del terreno che si vede lì, e lo copre se è lontano dal domatore. Così
// copre anche l'orda, che ha i suoi shader. L'orologio è quello del gioco.
uniform vec3 eye = vec3(0.0, 10.0, 10.0);
// Le direzioni dello sguardo ai quattro angoli: in alto a sinistra e a destra, in basso a sinistra e a destra.
uniform vec3 corner_a = vec3(0.0, -1.0, 0.0);
uniform vec3 corner_b = vec3(0.0, -1.0, 0.0);
uniform vec3 corner_c = vec3(0.0, -1.0, 0.0);
uniform vec3 corner_d = vec3(0.0, -1.0, 0.0);
uniform vec3 tamer = vec3(0.0);
// Fin dove si vede bene, e da dove non si vede quasi più niente.
uniform vec2 clear_span = vec2(4.5, 11.0);
uniform float strength = 0.0;
uniform float clock = 0.0;
uniform vec3 day_tint = vec3(1.0);
uniform vec3 mist_dark : source_color = vec3(0.3, 0.36, 0.39);
uniform vec3 mist_light : source_color = vec3(0.58, 0.65, 0.67);

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec3 way = mix(mix(corner_a, corner_b, UV.x), mix(corner_c, corner_d, UV.x), UV.y);
	vec2 p = tamer.xz + vec2(200.0);
	if (way.y < -0.001) { p = eye.xz + way.xz * min((tamer.y + 0.7 - eye.y) / way.y, 400.0); }
	// Due strati di banchi che scorrono in versi diversi.
	float banks = vnoise(p * 0.11 + vec2(clock * 0.22, clock * 0.06)) * 0.62 + vnoise(p * 0.27 - vec2(clock * 0.12, clock * 0.2)) * 0.38;
	// Verso l'orizzonte (si guarda fino a 20 gradi) i banchi si schiaccerebbero in righe: sfumano.
	banks = mix(banks, 0.5, smoothstep(34.0, 70.0, distance(p, tamer.xz)));
	float d = distance(p, tamer.xz) + (banks - 0.5) * 5.0;
	float thick = smoothstep(clear_span.x, clear_span.y, d);
	float near = 0.22 * smoothstep(0.4, 0.8, banks);
	COLOR = vec4(mix(mist_dark, mist_light, smoothstep(0.2, 0.8, banks)) * day_tint, max(thick * 0.95, near) * strength);
}
