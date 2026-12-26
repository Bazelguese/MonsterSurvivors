// La luce degli effetti (scoppi, fulmini) nella scena del duello: la prendono
// terreno, piante e figure. La manda VolumeEffects con lights_changed.
// Ogni luce: x, z del mondo, raggio (0 = spenta), non usato.
uniform vec4 lights[4];
// Il suo colore, già moltiplicato per la forza del momento.
uniform vec3 light_colors[4];

vec3 light_at(vec2 ground) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		if (lights[i].z > 0.0) {
			float near = clamp(1.0 - length(ground - lights[i].xy) / lights[i].z, 0.0, 1.0);
			sum += light_colors[i] * near * near;
		}
	}
	return sum;
}
