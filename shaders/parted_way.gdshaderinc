// Nelle carte girate dove si gioca (CardScene): quello che sta fra l'occhio e chi si guarda si apre.
// Chi si guarda, e quanto è largo il varco (0 = niente).
uniform vec3 parted_at = vec3(0.0);
uniform float parted_wide = 0.0;

bool in_the_way(vec3 point, vec3 eye) {
	if (parted_wide <= 0.0) {
		return false;
	}
	vec3 seen = parted_at - eye;
	float far = length(seen);
	seen /= far;
	vec3 to = point - eye;
	float deep = dot(to, seen);
	return deep < far + 0.4 && length(to - seen * deep) < parted_wide;
}
