// Rumore a macchie per la radura del duello (terreno, cielo, nebbia).
float grain(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float blotch(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(i + vec2(1.0, 0.0)), f.x), mix(grain(i + vec2(0.0, 1.0)), grain(i + vec2(1.0, 1.0)), f.x), f.y);
}

float blotches(vec2 p) {
	return blotch(p) * 0.55 + blotch(p * 2.1 + 7.3) * 0.3 + blotch(p * 4.3 + 1.7) * 0.15;
}
