// Gli scudi dell'assalto (ZonesShieldView): corteccia nera a tre toni come le rocce, con una vena viola
// accesa in mezzo.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
#include "res://shaders/moor.gdshaderinc"
uniform vec3 dark : source_color = vec3(0.05, 0.042, 0.036);
uniform vec3 mid : source_color = vec3(0.13, 0.098, 0.07);
uniform vec3 light : source_color = vec3(0.27, 0.205, 0.14);
uniform vec3 vein : source_color = vec3(0.78, 0.36, 0.98);
varying vec3 wp;
varying vec3 lp;

void vertex() {
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(cross(dFdy(wp), dFdx(wp)));
	if (dot(n, CAMERA_POSITION_WORLD - wp) < 0.0) { n = -n; }
	float l = dot(n, normalize(vec3(-0.55, 0.75, -0.1))) + (vnoise(floor(vec2(lp.x * 22.0, lp.y * 7.0)) * 0.6) - 0.5) * 0.5;
	vec3 c = mix(mix(dark, mid, smoothstep(0.02, 0.1, l)), light, smoothstep(0.56, 0.64, l));
	float line = abs(lp.x + sin(lp.y * 7.0) * 0.08);
	c = mix(c, vein * (0.75 + 0.25 * sin(clock * 3.0 - lp.y * 3.0)), smoothstep(0.05, 0.03, line) * step(0.12, lp.y) * step(lp.y, 0.72));
	ALBEDO = aired(c, length(VERTEX), wp.xz);
}
