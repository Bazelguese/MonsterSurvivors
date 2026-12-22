// I bagliori del duello (DuelSparks): alone, stella d'impatto, onda, fendente,
// colonna di luce, colpo in volo. Luce che si somma, a quadretti come gli
// effetti in pixel art del gioco, sopra a tutto.
shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, depth_test_disabled, shadows_disabled;

// DuelSparks.Kind.
uniform int kind = 0;
uniform vec3 color : source_color = vec3(1.0);
uniform float amount = 1.0;
// A che punto è, da 0 a 1.
uniform float share = 0.0;

const float PIXELS = 64.0;

float noise(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float halo(float far) {
	return pow(max(1.0 - far, 0.0), 2.2) * (1.0 - share);
}

// Quattro punte lunghe e quattro corte, che si aprono e si assottigliano.
float star(vec2 p, float far) {
	float grown = mix(0.55, 1.0, sqrt(share));
	float light = 0.0;
	for (int k = 0; k < 2; k++) {
		vec2 q = (k == 0 ? p : mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * p * 1.7) / grown;
		q = abs(q);
		float thick = mix(0.13, 0.02, share);
		light = max(light, smoothstep(thick, 0.0, min(q.x, q.y) + max(q.x, q.y) * thick));
	}
	return light * step(far, 1.0) * 1.8 * (1.0 - share * share) + halo(far * 1.6) * 1.4;
}

float ring(float far) {
	float edge = mix(0.12, 0.92, 1.0 - (1.0 - share) * (1.0 - share));
	float thick = mix(0.16, 0.025, share);
	return smoothstep(thick, 0.0, abs(far - edge)) * 1.5 * (1.0 - share * share);
}

// Una mezzaluna che si disegna da un capo all'altro e poi si spegne.
float slash(vec2 p) {
	float outer = length(p) - 0.86;
	float inner = length(p - vec2(-0.22, 0.14)) - 0.78;
	float moon = smoothstep(0.02, -0.03, outer) * smoothstep(-0.03, 0.05, inner);
	float turn = atan(p.y, p.x) / 6.2832 + 0.5;
	float drawn = step(turn, share * 2.6) * smoothstep(share * 1.6 - 0.75, share * 1.6 - 0.35, turn);
	return moon * drawn * 2.2;
}

// Dai piedi in su: larga alla base, coi granelli che salgono.
float beam(vec2 uv) {
	float across = abs(uv.x - 0.5) * 2.0;
	float up = 1.0 - uv.y;
	float open = smoothstep(0.0, 0.2, share) * (1.0 - smoothstep(0.6, 1.0, share));
	float body = smoothstep(0.8 * open + 0.02, 0.1, across) * pow(1.0 - up, 0.8) * open;
	vec2 cell = floor(vec2(uv.x * 14.0, (up - share * 1.4) * 26.0));
	float grain = step(0.93, noise(cell)) * step(across, 0.85) * (1.0 - up) * open;
	return body * 0.9 + grain * 1.8;
}

// La testa tonda in avanti (a destra) e la scia che si sfilaccia.
float comet(vec2 uv) {
	float back = clamp((0.86 - uv.x) / 0.86, 0.0, 1.0);
	float across = abs(uv.y - 0.5) * 2.0;
	float width = mix(0.62, 0.05, sqrt(back)) * step(uv.x, 0.86);
	float ragged = width * (0.8 + 0.4 * noise(floor(vec2(uv.x * 26.0 - share * 60.0, 0.0))));
	float tail = smoothstep(ragged, ragged * 0.35, across) * (1.0 - back) * 1.3;
	vec2 near = vec2((uv.x - 0.86) * 3.6, uv.y - 0.5) * 2.0;
	float head = smoothstep(0.62, 0.3, length(near)) * 2.0 + pow(max(1.0 - length(near), 0.0), 2.0) * 0.8;
	return tail + head;
}

void fragment() {
	vec2 grid = kind == 5 ? vec2(96.0, 28.0) : kind == 4 ? vec2(PIXELS * 0.5, PIXELS) : vec2(PIXELS);
	vec2 uv = (floor(UV * grid) + 0.5) / grid;
	vec2 p = uv * 2.0 - 1.0;
	float far = length(p);
	float light = 0.0;
	if (kind == 0) {
		light = halo(far) * 1.3;
	} else if (kind == 1) {
		light = star(p, far);
	} else if (kind == 2) {
		light = ring(far);
	} else if (kind == 3) {
		light = slash(p);
	} else if (kind == 4) {
		light = beam(uv);
	} else {
		light = comet(uv);
	}
	ALBEDO = mix(color, vec3(1.0), clamp(light - 0.9, 0.0, 1.0) * 0.85);
	ALPHA = clamp(light, 0.0, 1.0) * amount;
}
