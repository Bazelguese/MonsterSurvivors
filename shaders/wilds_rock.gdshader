shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
#include "res://shaders/wilds.gdshaderinc"
// Le pietre che non sono terreno: frane, lastre dell'affaccio, il Grande arco e il Dente nero.
uniform vec3 rock_dark : source_color;
uniform vec3 rock_mid : source_color;
uniform vec3 rock_light : source_color;
uniform vec3 moss : source_color;
uniform float mossy = 1.0;
// Quanto si vedono gli strati del canyon.
uniform float layered = 0.0;
uniform vec3 walker_at = vec3(0.0);
varying vec3 wp;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 ray = walker_at - eye;
	float full = length(ray); ray /= full;
	vec3 to = wp - eye;
	float along = dot(to, ray);
	if (along < full - 0.6 && length(to - ray * along) < 2.3 && mod(floor(FRAGCOORD.x / 3.0) + floor(FRAGCOORD.y / 3.0), 2.0) < 0.5) { discard; }
	vec3 n = normalize(cross(dFdy(wp), dFdx(wp)));
	if (dot(n, eye - wp) < 0.0) { n = -n; }
	float grid = length(to) < 80.0 ? 9.0 : 1.2;
	vec2 cell = floor(vec2(wp.x + wp.z, wp.y) * grid) / grid;
	float l = dot(n, sun_way) + (vnoise(cell * (grid > 2.0 ? 1.6 : 0.12)) - 0.5) * 0.16;
	vec3 c = mix(rock_dark, rock_mid, smoothstep(0.02, 0.10, l));
	c = mix(c, rock_light, smoothstep(0.50, 0.58, l));
	float bend = wp.y + (vnoise(wp.xz * 0.05) - 0.5) * 5.0;
	c = mix(c, c * (vnoise(vec2(floor(bend * 0.36) * 7.3, 3.0)) < 0.5 ? 0.80 : 1.10), layered);
	c = mix(c, moss, mossy * smoothstep(0.70, 0.74, n.y + (vnoise(wp.xz * 1.3) - 0.5) * 0.34) * 0.9);
	c = mix(c, lit_by(c, smoothstep(0.02, 0.10, l)), hour_light);
	ALBEDO = aired(c, wp, eye);
}
