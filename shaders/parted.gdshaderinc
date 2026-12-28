// L'erba si apre davanti al protagonista di una scena (EvolutionScene, segnale grass_parted): lungo la
// strada dello sguardo, da lui alla telecamera, chi cresce a terra si fa piccolo. Spento = niente.
// Dove sta (x, z), quanto è larga la strada, quanto è aperta (0-1); e fin dove va, verso la telecamera.
uniform vec4 parted = vec4(0.0);
uniform vec2 parted_way = vec2(0.0);

// Quanto resta di chi cresce in quel punto (1 = intero).
float parted_at(vec2 p) {
	if (parted.w <= 0.0) {
		return 1.0;
	}
	float t = clamp(dot(p - parted.xy, parted_way) / max(dot(parted_way, parted_way), 1e-6), 0.0, 1.0);
	float far = distance(p, parted.xy + parted_way * t);
	return 1.0 - parted.w * (1.0 - smoothstep(parted.z, parted.z * 1.3, far));
}
