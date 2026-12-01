shader_type spatial;
render_mode unshaded;
// Proiettile segnaposto: un disco chiaro al centro, del colore del tipo al bordo.
// Il colore arriva da ogni singolo proiettile (colore d'istanza del MultiMesh).

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	if (d > 1.0) {
		discard;
	}
	ALBEDO = mix(vec3(1.0), COLOR.rgb, smoothstep(0.25, 0.85, d));
}
