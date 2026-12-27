shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add;
// Gli occhi dell'orda sull'altra riva del lago delle domande: ogni riquadro è un paio d'occhi, che si apre
// quando la paura arriva al suo turno, guarda verso chi guarda e ogni tanto batte le palpebre.
// COLOR della copia: il suo turno (0-1), quanto è inclinato, il suo seme.

uniform float clock = 0.0;
uniform float fear = 0.0;

varying vec3 own;

void vertex() {
	own = COLOR.rgb;
}

float eye(vec2 p, float open, float tilt) {
	p = vec2(p.x + p.y * tilt, p.y - p.x * tilt);
	// Una mandorla: larga in mezzo, a punta ai lati.
	float lid = (1.0 - p.x * p.x) * 0.52 * open;
	return smoothstep(0.10, -0.05, abs(p.y) - lid) * step(abs(p.x), 1.0) * smoothstep(0.0, 0.2, open);
}

void fragment() {
	float open = smoothstep(own.x * 0.82, own.x * 0.82 + 0.16, fear);
	float blink = fract(clock * (0.10 + own.z * 0.08) + own.z * 7.0);
	open *= 1.0 - smoothstep(0.965, 0.98, blink) * smoothstep(1.0, 0.985, blink);
	vec2 p = (UV - 0.5) * vec2(5.2, -5.2);
	float left = eye(vec2(p.x + 1.45, p.y), open, 0.34 + own.y * 0.2);
	float right = eye(vec2(-p.x + 1.45, p.y), open, 0.34 + own.y * 0.2);
	float lit = max(left, right);
	float near = min(length(vec2(abs(p.x) - 1.45, p.y)), 2.0);
	ALBEDO = vec3(1.0, 0.10, 0.05) * lit * 1.5 + vec3(1.0, 0.55, 0.35) * smoothstep(0.55, 0.0, near) * lit * 0.6 + vec3(0.5, 0.02, 0.01) * exp(-near * 2.6) * open * 0.55;
	ALPHA = 1.0;
}
