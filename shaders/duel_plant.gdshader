// Pini, alberi secchi, pietre ed erba della radura: tante copie di un disegno
// (MultiMesh). Dati di ogni copia: rgb = tinta, a = quanto dondola in cima.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://shaders/duel_light.gdshaderinc"
#include "res://shaders/duel_gust.gdshaderinc"

// Di quanto si è girata la camera da quando sono state piantate (radianti).
// L'orologio della radura (DuelScenery): rallenta con la scena.
uniform float clock = 0.0;
uniform float turned = 0.0;
// Quanto la voce piega chi ondeggia nel vento (volte quanto ondeggia).
const float GIVES = 9.0;
uniform sampler2D sprite : source_color, filter_nearest_mipmap, repeat_disable;

varying flat vec3 tint;
varying flat vec3 glow;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	float up = 1.0 - UV.y;
	VERTEX.x += up * up * INSTANCE_CUSTOM.a * sin(clock * 1.7 + root.x * 0.9 + root.y);
	VERTEX.xz = vec2(VERTEX.x * cos(turned), -VERTEX.x * sin(turned));
	// La voce del boss: ciuffi e rami si coricano, i tronchi si piegano appena (come nel vento).
	vec2 gust = gusted(root, clock) * min(INSTANCE_CUSTOM.a * GIVES, 1.0) * up * up;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(gust.x, -length(gust) * 0.45, gust.y, 0.0)).xyz;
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
