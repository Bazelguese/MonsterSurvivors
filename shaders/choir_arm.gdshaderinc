// Il braccio che regge una maschera del Coro, uguale per il disegno e per l'ombra: nel modello c'è solo quanto
// ogni punto sta fuori dall'osso; qui prende posto, gomito e verso. Misure di una maschera. Gli stessi conti
// li fa ChoirModel.arm_of: si cambiano insieme. Numeri: data/config/choir_model.tres, "Le braccia".

// Il polso delle mani che la prendono di lato, e di quelle che la prendono da sopra la fronte.
uniform vec3 arm_wrist = vec3(-0.235, -0.195, -0.235);
uniform vec3 arm_wrist_top = vec3(0.02, -0.245, -0.235);
uniform float arm_length = 2.0;
uniform vec2 arm_bend = vec2(0.5, -0.3);
uniform vec2 arm_low = vec2(1.0, 2.6);
uniform float ground = 0.0;
// Quanto si stringe la stoffa strappata attorno a un braccio che si è staccato.
uniform float torn_tight = 0.42;

// where.x = 200 al polso, 201 alla spalla (da 300 a 301 la stoffa strappata); where.y = la presa: 1 o -1 di lato,
// 2 da sopra; root = da dove esce; swing = di quanto il gomito gira attorno al braccio (da 0 a 1, 0,5 = come cade
// da solo); told = di quanto è torto il polso rispetto al gomito (radianti), più 32 se il braccio si è
// staccato, più 64 se viene dal buio del cappuccio (choir_in_dark: quanto resta in luce).
float choir_in_dark(float where, float told) {
	return told > 48.0 ? 1.0 - smoothstep(200.0, 200.6, where) : 1.0;
}

void choir_arm(inout vec3 vertex, inout vec3 normal, vec2 where, vec3 root, float swing, float told, mat4 model) {
	float cloth = step(300.0, where.x);
	float part = where.x - 200.0 - 100.0 * cloth;
	told -= told > 48.0 ? 64.0 : 0.0;
	float loose = step(16.0, told);
	float hand = where.y > 1.5 ? 1.0 : where.y;
	vec3 wrist = where.y > 1.5 ? arm_wrist_top : arm_wrist * vec3(hand, 1.0, 1.0);
	vec3 whole = root - wrist;
	float reach = max(length(whole), 0.01);
	vec3 axis = whole / reach;
	vec3 down = normalize(-transpose(mat3(model))[1]);
	vec3 bend = mix(-down, down, smoothstep(arm_low.x, arm_low.y, model[3].y - ground)) + vec3(arm_bend.x * hand, 0.0, arm_bend.y);
	bend = normalize(bend - axis * dot(bend, axis));
	float turned = (swing - 0.5) * 6.2831853;
	bend = bend * cos(turned) + cross(axis, bend) * sin(turned);
	float longer = max(arm_length, reach * 1.02);
	vec3 elbow = wrist + whole * 0.5 + bend * 0.5 * sqrt(longer * longer - reach * reach);
	vec3 along = normalize(part < 0.49 ? elbow - wrist : (part > 0.51 ? root - elbow : whole));
	vec3 at = part < 0.5 ? mix(wrist, elbow, part * 2.0) : mix(elbow, root, part * 2.0 - 1.0);
	vec3 side = normalize(cross(along, bend));
	vec3 up = cross(along, side);
	// L'avambraccio si torce piano dal polso al gomito, come fanno le due ossa vere.
	float twist = (told - 32.0 * loose) * (1.0 - smoothstep(0.02, 0.45, part)) * (1.0 - cloth);
	float c = cos(twist);
	float s = sin(twist);
	vertex.xy = mat2(vec2(c, s), vec2(-s, c)) * vertex.xy;
	normal.xy = mat2(vec2(c, s), vec2(-s, c)) * normal.xy;
	if (cloth > 0.5 && loose > 0.5) {
		vertex.xy = normalize(vertex.xy) * min(length(vertex.xy), 0.13 + length(vertex.xy) * torn_tight * 0.35);
		normal.z *= 0.2;
	}
	vertex = at + side * vertex.x + up * vertex.y;
	normal = side * normal.x + up * normal.y + along * normal.z;
}
