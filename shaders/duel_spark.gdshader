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

// Quanta scia ha già dietro un colpo in volo (da 0 a 1).
uniform float trail = 1.0;

const float PIXELS = 64.0;

float noise(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float halo(float far) {
	return pow(max(1.0 - far, 0.0), 2.2) * (1.0 - share);
}

// Otto punte, quattro lunghe e quattro corte, che si aprono e si assottigliano
// attorno a un nocciolo piccolo.
float star(vec2 p, float far) {
	float grown = mix(0.6, 1.0, sqrt(share));
	float light = 0.0;
	for (int k = 0; k < 2; k++) {
		vec2 q = abs((k == 0 ? p : mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * p * 1.8) / grown);
		// Larga al centro, a punta in fondo.
		float along = max(q.x, q.y);
		float thick = mix(0.34, 0.1, share) * pow(max(1.0 - along, 0.0), 1.6);
		light = max(light, smoothstep(thick, thick * 0.3, min(q.x, q.y)) * step(along, 0.98));
	}
	return light * 2.0 * (1.0 - share * share) + halo(far * 2.0) * 0.35;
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
	vec2 cell = floor(vec2(uv.x * 28.0, (up - share * 1.4) * 56.0));
	float grain = step(0.95, noise(cell)) * step(across, 0.85) * (1.0 - up) * open;
	return body * 0.4 + grain * 0.9;
}

// La testa tonda in avanti (a destra) e la scia che si sfilaccia.
float comet(vec2 uv) {
	float back = clamp((0.86 - uv.x) / 0.86, 0.0, 1.0);
	float across = abs(uv.y - 0.5) * 2.0;
	float width = mix(0.5, 0.05, sqrt(back)) * smoothstep(0.9, 0.84, uv.x);
	float ragged = width * (0.8 + 0.4 * noise(floor(vec2(uv.x * 26.0 - share * 60.0, 0.0))));
	float tail = smoothstep(ragged, ragged * 0.35, across) * max(1.0 - back / trail, 0.0) * 1.3;
	vec2 near = vec2((uv.x - 0.86) * 3.6, uv.y - 0.5) * 2.0;
	float head = smoothstep(0.78, 0.4, length(near)) * 2.0 + pow(max(1.0 - length(near), 0.0), 2.0) * 0.8;
	return tail * step(uv.x, 0.88) + head;
}

// Quattro angoli che arrivano girando, si chiudono e restano a pulsare.
float target(vec2 p) {
	float shut = clamp(share * 2.5, 0.0, 1.0);
	shut = 1.0 - pow(1.0 - shut, 3.0);
	float turn = (1.0 - shut) * 0.9;
	p = abs(mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p);
	float edge = mix(0.68, 0.6, shut) + 0.03 * sin(share * 40.0) * step(0.999, shut);
	float line = smoothstep(0.045, 0.02, abs(max(p.x, p.y) - edge)) * step(edge * 0.55, min(p.x, p.y));
	float tick = smoothstep(0.03, 0.01, min(p.x, p.y)) * step(edge * 0.86, max(p.x, p.y)) * step(max(p.x, p.y), edge * 1.18);
	return (line + tick) * 1.05 * smoothstep(0.0, 0.12, share) * (1.0 - smoothstep(0.82, 1.0, share));
}

// Scie sottili che dal bordo corrono al centro, e il centro che si accende.
float draw(vec2 p, float far) {
	float slices = 22.0;
	float around = (atan(p.y, p.x) / 6.2832 + 0.5) * slices;
	float id = floor(around);
	float run = fract(share * 2.2 + noise(vec2(id, 3.0)));
	float head = 1.0 - run;
	float along = smoothstep(head + 0.3, head, far) * step(head, far);
	float across = smoothstep(0.32, 0.08, abs(fract(around) - 0.5));
	float streak = along * across * smoothstep(1.0, 0.8, far) * step(0.12, far);
	float open = smoothstep(0.0, 0.1, share) * (1.0 - smoothstep(0.96, 1.0, share));
	return (streak * 1.2 + pow(max(1.0 - far * 2.2, 0.0), 2.0) * share * 0.9) * open;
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
	} else if (kind == 6) {
		light = target(p);
	} else if (kind == 7) {
		light = draw(p, far);
	} else {
		light = comet(uv);
	}
	ALBEDO = mix(color, vec3(1.0), clamp(light - 0.9, 0.0, 1.0) * 0.85);
	ALPHA = clamp(light, 0.0, 1.0) * amount;
}
