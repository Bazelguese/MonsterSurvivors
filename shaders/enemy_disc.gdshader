shader_type spatial;
render_mode unshaded;
// Nemico segnaposto: un disco colorato con il bordo scuro, disegnato su un quad.
// Il colore arriva da ogni singolo nemico (colore d'istanza del MultiMesh).

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	if (d > 1.0) {
		discard;
	}
	ALBEDO = mix(COLOR.rgb, COLOR.rgb * 0.3, step(0.78, d));
}
