shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://shaders/wilds.gdshaderinc"
// Il mare e il fiume in fondo alla gola: un piano solo, colorato da quanto è fondo.
uniform vec3 deep : source_color;
uniform vec3 middle : source_color;
uniform vec3 shallow : source_color;
uniform vec3 foam : source_color;
varying vec3 wp;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float away = length(wp - CAMERA_POSITION_WORLD);
	float grid = away < 200.0 ? 2.5 : 0.5;
	vec2 p = floor(wp.xz * grid) / grid;
	vec2 at = (wp.xz - terrain_rect.xy) / terrain_rect.zw;
	float outside = step(0.5, max(abs(at.x - 0.5), abs(at.y - 0.5)));
	float d = mix(wp.y - ground_at(wp.xz), 55.0, outside) + (fbm(p * 0.09 + clock * 0.02) - 0.5) * 5.0;
	float w = vnoise(vec2(p.x * 0.06 + vnoise(p * 0.03) * 2.0, p.y * 0.26 - clock * 0.12));
	vec3 c = d < 3.0 ? shallow : (d < 13.0 ? mix(shallow, middle, 0.7) : (d < 40.0 ? middle : deep));
	float surf = sin(clock * 0.7 + p.x * 0.02) * 1.2;
	c = mix(c, foam, step(d, 1.6 + surf * 0.5));
	c = mix(c, foam, 0.6 * step(abs(d - 6.0 - surf), 0.5));
	c = mix(c, foam, 0.45 * step(abs(w - 0.5), 0.018) * step(3.0, d));
	c *= 0.93 + 0.12 * step(0.5, fbm(p * vec2(0.01, 0.03)));
	c = mix(c, vec3(1.0, 0.97, 0.86), step(0.992, h21(floor(wp.xz * 0.7) + floor(clock * 1.7))) * step(8.0, d) * 0.8 * smoothstep(900.0, 200.0, away));
	c = mix(c, lit_by(c, 0.8), hour_light);
	ALBEDO = aired(c, wp, CAMERA_POSITION_WORLD);
}
