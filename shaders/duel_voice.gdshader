// La voce del boss che attraversa la radura (DuelVoice): un anello di fiato, morbido, che si somma a
// quello che c'è dietro. UV.x gira attorno, UV.y va dal davanti (0) alla coda (1).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// Quanto è forte (0 = non c'è) e di che colore.
uniform float force = 0.0;
uniform vec3 tint : source_color = vec3(1.0, 0.3, 0.2);
uniform float seed = 0.0;

void vertex() {
	// Non è un anello perfetto: ogni spicchio arriva un po' prima o un po' dopo.
	float around = UV.x * 6.2832;
	float torn = sin(around * 2.0 + seed) * 0.6 + sin(around * 5.0 - seed * 1.7) * 0.4;
	VERTEX *= 1.0 + 0.06 * torn;
	VERTEX.z += 0.14 * torn;
}

void fragment() {
	// Pieno poco dietro il davanti, poi si perde; qualche filo più lungo degli altri.
	float around = UV.x * 6.2832;
	float hair = 0.5 + 0.5 * sin(around * 23.0 + seed * 5.0 + sin(around * 7.0) * 1.5);
	float band = smoothstep(0.0, 0.16, UV.y) * smoothstep(0.75, 0.18, UV.y);
	// Di taglio si accumulerebbe in un filo: lì si spegne.
	float facing = smoothstep(0.0, 0.6, abs(dot(normalize(NORMAL), normalize(VIEW))));
	// Fiato, non magia: cenere, con dentro un po' della brace che ha in gola.
	vec3 breath = mix(vec3(0.34, 0.27, 0.36), tint * 0.75, 0.30);
	ALBEDO = breath * band * mix(0.36, 0.78, facing) * (0.65 + 0.35 * hair) * force;
}
