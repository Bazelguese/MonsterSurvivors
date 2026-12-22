shader_type spatial;
// L'ombra a terra di una cosa che vola (sistema VolumeEffects): un ovale
// scuro a scacchi, più rado quanto più la cosa è in alto.
// Colore d'istanza: r, g = larghezza e altezza in pixel, b = quanto è fitta (0-1).
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

#include "res://shaders/terrain.gdshaderinc"

const vec3 SHADE = vec3(0.03, 0.03, 0.05);
const float BAYER[16] = float[16](0.03, 0.53, 0.16, 0.66, 0.78, 0.28, 0.91, 0.41, 0.22, 0.72, 0.09, 0.59, 0.97, 0.47, 0.84, 0.34);

varying vec4 info;

void vertex() {
	info = COLOR;
	if (terrain_size > 0.0) {
		VERTEX += (inverse(MODEL_MATRIX) * vec4(0.0, ground_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz), 0.0, 0.0)).xyz;
	}
}

void fragment() {
	vec2 dims = max(floor(info.xy + 0.5), vec2(1.0));
	vec2 cell = min(floor(UV * dims), dims - 1.0);
	vec2 p = (cell + 0.5) / dims * 2.0 - 1.0;
	if (dot(p, p) > 1.0 || info.b <= BAYER[(int(cell.y) & 3) * 4 + (int(cell.x) & 3)]) {
		discard;
	}
	ALBEDO = SHADE;
}
