// Pini, alberi secchi, pietre ed erba della radura: tante copie di un disegno
// (MultiMesh). Dati di ogni copia: rgb = tinta, a = quanto dondola in cima.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/duel_light.gdshaderinc"

uniform sampler2D sprite : source_color, filter_nearest_mipmap, repeat_disable;

varying flat vec3 tint;
varying flat vec3 glow;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	float up = 1.0 - UV.y;
	VERTEX.x += up * up * INSTANCE_CUSTOM.a * sin(TIME * 1.7 + root.x * 0.9 + root.y);
	tint = INSTANCE_CUSTOM.rgb;
	glow = light_at(root);
}

void fragment() {
	vec4 texel = texture(sprite, UV);
	if (texel.a < 0.5) {
		discard;
	}
	ALBEDO = texel.rgb * (tint + glow * 2.0);
}
