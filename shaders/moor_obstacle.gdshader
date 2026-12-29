// Gli ostacoli della corruzione e i loro pezzi sparsi nell'arena (prova sulla brughiera,
// C8): tre toni come le rocce, con crepe accese che battono. Quando passa l'onda del
// terreno nuovo ogni pezzo cambia colore e misura, o spunta se prima non c'era.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
#include "res://shaders/moor.gdshaderinc"
#include "res://shaders/parted_way.gdshaderinc"
uniform vec3 dark : source_color;
uniform vec3 mid : source_color;
uniform vec3 light : source_color;
uniform vec3 tint : source_color;
uniform vec3 after_dark : source_color;
uniform vec3 after_mid : source_color;
uniform vec3 after_light : source_color;
uniform vec3 after_tint : source_color;
// Quanto brillano le crepe prima e dopo.
uniform vec2 lit = vec2(1.0, 0.0);
// Da dove parte l'onda e fin dove è arrivata.
uniform vec3 wave = vec3(0.0);
// Quanto sono grandi prima e dopo (prima 0 = spuntano con l'onda), e quanto resta di tutto.
uniform vec2 sizes = vec2(1.0);
uniform float left = 1.0;
varying vec3 wp;
varying vec3 lp;
varying float turned;

void vertex() {
	vec2 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz;
	turned = wave.z > 0.0 ? smoothstep(0.0, 2.5, wave.z - distance(root, wave.xy)) : 0.0;
	lp = VERTEX;
	VERTEX *= mix(sizes.x, sizes.y, turned) * (1.0 + 0.35 * sin(turned * 3.1416)) * left;
	VERTEX += NORMAL * 0.03 * max(sin(clock * 2.4 - lp.y * 1.4), 0.0) * mix(lit.x, lit.y, turned);
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (in_the_way(wp, CAMERA_POSITION_WORLD)) { discard; }
	vec3 n = normalize(cross(dFdy(wp), dFdx(wp)));
	if (dot(n, CAMERA_POSITION_WORLD - wp) < 0.0) { n = -n; }
	float l = dot(n, normalize(vec3(-0.55, 0.75, -0.1))) + (vnoise(floor(vec2(wp.x + wp.z, wp.y) * 10.0) * 0.16) - 0.5) * 0.35;
	vec3 c = mix(mix(dark, after_dark, turned), mix(mid, after_mid, turned), smoothstep(0.08, 0.14, l));
	c = mix(c, mix(light, after_light, turned), smoothstep(0.58, 0.64, l));
	float crack = smoothstep(0.1, 0.04, abs(vnoise(vec2((lp.x - lp.z) * 1.7, lp.y * 1.1 + 3.0)) - 0.5));
	float pulse = 0.65 + 0.35 * sin(clock * 2.4 - lp.y * 1.4);
	float shine = crack * mix(lit.x, lit.y, turned);
	c = mix(c, mix(tint, after_tint, turned) * (0.7 + 0.6 * pulse), shine);
	// La cresta dell'onda.
	c = mix(c, vec3(1.0), 0.8 * sin(turned * 3.1416));
	ALBEDO = aired(c, length(VERTEX), wp.xz);
}
