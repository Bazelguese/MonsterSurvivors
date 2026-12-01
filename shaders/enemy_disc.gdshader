shader_type spatial;
render_mode unshaded;
// Nemico segnaposto: un disco su un quad, con il bordo scuro.
// Il centro ha il colore del primo tipo (colore d'istanza del MultiMesh),
// la fascia attorno quello del secondo (dato extra d'istanza): per i nemici
// con un tipo solo i due colori sono uguali e la fascia non si nota.

varying vec4 ring_color;

void vertex() {
	ring_color = INSTANCE_CUSTOM;
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	if (d > 1.0) {
		discard;
	}
	vec3 body = mix(COLOR.rgb, ring_color.rgb, step(0.5, d));
	ALBEDO = mix(body, body * 0.3, step(0.8, d));
}
