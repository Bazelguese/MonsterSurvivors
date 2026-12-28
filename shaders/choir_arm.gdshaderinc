// Il braccio che regge una maschera del Coro, uguale per il disegno e per l'ombra: nel modello c'è solo quanto
// ogni punto sta fuori dall'osso; qui prende posto, gomito e verso. Misure di una maschera. Gli stessi conti
// li fa ChoirModel.arm_of: si cambiano insieme. Numeri: data/config/choir_model.tres, "Le braccia".

uniform vec3 arm_wrist = vec3(0.05, -0.17, -0.2);
uniform float arm_length = 2.0;
uniform vec2 arm_bend = vec2(0.5, -0.3);
uniform vec2 arm_low = vec2(1.0, 2.6);
uniform float ground = 0.0;

// where.x = 200 al polso, 201 alla spalla; where.y = da che parte sta la mano; root = da dove esce;
// swing = di quanto il gomito gira attorno al braccio (da 0 a 1, 0,5 = come cade da solo).
void choir_arm(inout vec3 vertex, inout vec3 normal, vec2 where, vec3 root, float swing, mat4 model) {
	float part = where.x - 200.0;
	vec3 wrist = arm_wrist * vec3(where.y, 1.0, 1.0);
	vec3 whole = root - wrist;
	float reach = max(length(whole), 0.01);
	vec3 axis = whole / reach;
	vec3 down = normalize(-transpose(mat3(model))[1]);
	vec3 bend = mix(-down, down, smoothstep(arm_low.x, arm_low.y, model[3].y - ground)) + vec3(arm_bend.x * where.y, 0.0, arm_bend.y);
	bend = normalize(bend - axis * dot(bend, axis));
	float turned = (swing - 0.5) * 6.2831853;
	bend = bend * cos(turned) + cross(axis, bend) * sin(turned);
	float longer = max(arm_length, reach * 1.02);
	vec3 elbow = wrist + whole * 0.5 + bend * 0.5 * sqrt(longer * longer - reach * reach);
	vec3 along = part < 0.48 ? elbow - wrist : (part > 0.52 ? root - elbow : whole);
	vec3 at = part < 0.5 ? mix(wrist, elbow, part * 2.0) : mix(elbow, root, part * 2.0 - 1.0);
	vec3 side = normalize(cross(along, bend));
	vec3 up = normalize(cross(along, side));
	vertex = at + side * vertex.x + up * vertex.y;
	normal = side * normal.x + up * normal.y;
}
