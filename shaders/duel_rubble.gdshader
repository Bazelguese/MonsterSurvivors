shader_type spatial;
render_mode unshaded, cull_back;
// Le schegge che saltano da terra quando il boss col corpo in 3D colpisce (DuelRubble): sassi a facce
// piatte, tre toni netti come lui, un filo di luna dall'alto. Il colore arriva da ogni copia.

uniform vec3 moon_direction = vec3(-0.5, 0.8, 0.3);

varying flat vec3 face;
varying flat vec4 tint;

void vertex() {
	face = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	tint = COLOR;
}

void fragment() {
	float light = dot(face, normalize(moon_direction));
	ALBEDO = tint.rgb * (light > 0.45 ? 1.45 : light > -0.1 ? 1.0 : 0.5);
}
