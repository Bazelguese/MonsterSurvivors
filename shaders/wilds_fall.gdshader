shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
#include "res://shaders/wilds.gdshaderinc"
// La Gran cascata, vista da lontano: strisce d'acqua che scendono piano, perché è altissima.
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 q = floor(UV * vec2(30.0, 60.0)) / vec2(30.0, 60.0);
	float s = vnoise(vec2(q.x * 16.0, q.y * 3.0 - clock * 0.55)) * 0.6 + vnoise(vec2(q.x * 34.0, q.y * 9.0 - clock * 1.5)) * 0.4;
	float side = min(UV.x, 1.0 - UV.x);
	if (side < 0.09 * vnoise(vec2(q.y * 9.0, step(0.5, UV.x) * 5.0))) { discard; }
	vec3 c = s < 0.38 ? vec3(0.45, 0.68, 0.72) : (s < 0.58 ? vec3(0.70, 0.86, 0.86) : vec3(0.95, 0.98, 0.95));
	c = mix(c, vec3(0.97), smoothstep(0.75, 1.0, UV.y) * 0.8);
	c = mix(c, lit_by(c, 0.8), hour_light);
	ALBEDO = aired(c, wp, CAMERA_POSITION_WORLD);
}
