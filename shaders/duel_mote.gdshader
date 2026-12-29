// Il pulviscolo che galleggia nella radura: granelli chiari che salgono piano
// e si accendono e spengono. Dati di ogni copia: r = fase, g = altezza.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;

#include "res://shaders/duel_gust.gdshaderinc"

const float ROOM = 5.0;

// L'orologio della radura (DuelScenery): rallenta con la scena.
uniform float clock = 0.0;
uniform vec3 color : source_color = vec3(0.7, 0.5, 1.0);

varying flat float bright;

void vertex() {
	float phase = INSTANCE_CUSTOM.r * 6.2832;
	float up = mod(INSTANCE_CUSTOM.g * ROOM + clock * 0.18, ROOM);
	VERTEX += vec3(sin(clock * 0.4 + phase) * 0.5, up, 0.0);
	vec2 gust = gusted(MODEL_MATRIX[3].xz, clock);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(vec3(gust.x, length(gust) * 0.4, gust.y) * 1.6, 0.0)).xyz;
	bright = (0.35 + 0.65 * abs(sin(clock * 0.9 + phase))) * smoothstep(0.0, 0.6, up) * smoothstep(ROOM, ROOM - 1.5, up);
}

void fragment() {
	ALBEDO = color;
	ALPHA = bright;
}
