// La vena della tana e la pietra dormiente (prova sulla brughiera): tre toni come le
// rocce, con crepe accese del colore del segno che battono. Spenta, restano scure.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
#include "res://shaders/moor.gdshaderinc"
uniform vec3 dark : source_color;
uniform vec3 mid : source_color;
uniform vec3 light : source_color;
uniform vec3 tint : source_color;
// Quanto è viva (0-1), e il lampo di un colpo.
uniform float alive = 1.0;
uniform float flash = 0.0;
// 1 = pietra: al posto delle crepe ha un segno rotondo davanti e dietro.
uniform float is_stone = 0.0;
uniform float beat = 2.4;
varying vec3 wp;
varying vec3 lp;

void vertex() {
	float throb = is_stone > 0.5 ? 0.0 : 0.05 * alive * max(sin(clock * beat - VERTEX.y * 1.4), 0.0) + flash * 0.12;
	VERTEX += NORMAL * throb;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lp = VERTEX;
}

void fragment() {
	vec3 n = normalize(cross(dFdy(wp), dFdx(wp)));
	if (dot(n, CAMERA_POSITION_WORLD - wp) < 0.0) { n = -n; }
	float l = dot(n, normalize(vec3(-0.55, 0.75, -0.1))) + (vnoise(floor(vec2(wp.x + wp.z, wp.y) * 10.0) * 0.16) - 0.5) * 0.35;
	vec3 c = mix(dark, mid, smoothstep(0.08, 0.14, l));
	c = mix(c, light, smoothstep(0.58, 0.64, l));
	float cracks = smoothstep(0.1, 0.04, abs(vnoise(vec2((lp.x - lp.z) * 1.7, lp.y * 1.1 + 3.0)) - 0.5));
	float up = lp.y - 0.62;
	float seal = smoothstep(0.07, 0.04, abs(length(vec2(lp.x * 0.9, up)) - 0.3)) + smoothstep(0.12, 0.08, length(vec2(lp.x * 0.9, up)));
	float lit = clamp(mix(cracks, seal + cracks * 0.35, is_stone), 0.0, 1.0);
	float pulse = 0.65 + 0.35 * sin(clock * beat - lp.y * 1.4);
	c = mix(c, c * 0.35, lit);
	c = mix(c, tint * (0.7 + 0.6 * pulse), lit * alive);
	c = mix(c, vec3(1.0), flash * 0.7);
	ALBEDO = aired(c, length(VERTEX), wp.xz);
}
