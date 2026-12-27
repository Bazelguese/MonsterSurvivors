shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add;
// Le luci che salgono dall'acqua nel lago delle domande, del colore della sciarpa: ognuna nasce a pelo
// d'acqua, sale ondeggiando e si spegne. COLOR della copia: turno, altezza a cui arriva, seme.

uniform float clock = 0.0;
uniform float amount = 0.0;
uniform vec3 tone = vec3(0.8, 0.7, 0.5);

varying float glow;

void vertex() {
	float seed = COLOR.b * 40.0;
	float life = fract(clock * (0.045 + COLOR.b * 0.03) + COLOR.r * 5.3);
	vec3 at = MODEL_MATRIX[3].xyz;
	at.y = 0.03 + life * (1.2 + COLOR.g * 3.4);
	at.x += sin(clock * 0.6 + seed) * 0.22 * life;
	at.z += cos(clock * 0.47 + seed * 1.7) * 0.22 * life;
	glow = smoothstep(0.0, 0.10, life) * smoothstep(1.0, 0.55, life) * (0.72 + 0.28 * sin(clock * 2.6 + seed));
	glow *= smoothstep(COLOR.r * 0.8, COLOR.r * 0.8 + 0.2, amount);
	// Una luce a un palmo dalla camera sembrerebbe un'altra luna.
	glow *= smoothstep(1.2, 3.0, distance(at, INV_VIEW_MATRIX[3].xyz));
	float size = 0.15 + COLOR.g * 0.16;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * size, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * size, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * size, 0.0), vec4(at, 1.0));
}

void fragment() {
	float off = length(UV - 0.5) * 2.0;
	float core = smoothstep(0.24, 0.12, off);
	ALBEDO = (tone * exp(-off * 4.2) * smoothstep(1.0, 0.7, off) * 0.75 + mix(tone, vec3(1.0), 0.6) * core) * glow;
	ALPHA = 1.0;
}
