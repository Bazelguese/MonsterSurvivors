// Per i corpi con le ossa corrotti (elite_body, return_body): sotto ogni pezzo il disegno continua, quindi lo
// stesso occhio c'è più volte. Questo dice se il pezzo è quello che si vede nel disegno intero (1) o uno di sotto (0).
// Si guarda anche il punto accanto: sui contorni sottili i due disegni non cadono mai proprio uguali.
float is_front(vec3 color, vec2 at) {
	vec2 near = 2.0 / vec2(textureSize(whole, 0));
	float off = distance(color, textureLod(whole, at, 0.0).rgb);
	for (int k = 0; k < 8; k++) {
		float turn = float(k) * 0.7854;
		off = min(off, distance(color, textureLod(whole, at + vec2(cos(turn), sin(turn)) * near * (k % 2 == 0 ? 1.0 : 0.5), 0.0).rgb));
	}
	return step(off, 0.25);
}
