shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
#include "res://shaders/moor.gdshaderinc"
#include "res://shaders/parted_way.gdshaderinc"
uniform vec3 rock_dark : source_color;
uniform vec3 rock_mid : source_color;
uniform vec3 rock_light : source_color;
uniform vec3 moss : source_color;
uniform vec3 free_moss : source_color;
uniform vec3 rune : source_color = vec3(0.5, 0.9, 1.0);
uniform vec3 walker_at = vec3(0.0);
varying vec3 wp;
varying vec3 lp;
// 1 = una pietra del Cerchio, col suo segno inciso.
varying flat float standing;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lp = VERTEX;
	// Ogni pezzo scende tutto intero.
	float down = sunken(MODEL_MATRIX[3].xz);
	if (down > 0.0) {
		wp.y -= down;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	}
	standing = INSTANCE_CUSTOM.x;
}

void fragment() {
	// Una roccia fra la camera e la squadra si dirada a scacchi.
	vec3 ray = walker_at - CAMERA_POSITION_WORLD;
	float full = length(ray);
	ray /= full;
	vec3 to = wp - CAMERA_POSITION_WORLD;
	float along = dot(to, ray);
	if (along < full - 0.6 && length(to - ray * along) < 2.3 && mod(floor(FRAGCOORD.x / 3.0) + floor(FRAGCOORD.y / 3.0), 2.0) < 0.5) { discard; }
	if (in_the_way(wp, CAMERA_POSITION_WORLD)) { discard; }
	vec3 n = normalize(cross(dFdy(wp), dFdx(wp)));
	if (dot(n, CAMERA_POSITION_WORLD - wp) < 0.0) { n = -n; }
	vec2 cellp = floor(vec2(wp.x + wp.z, wp.y) * 10.0) / 10.0;
	float l = dot(n, normalize(vec3(-0.55, 0.75, -0.1))) + (vnoise(cellp * 1.6) - 0.5) * 0.35;
	vec3 c = mix(rock_dark, rock_mid, smoothstep(0.08, 0.14, l));
	c = mix(c, rock_light, smoothstep(0.58, 0.64, l)) * day_tint;
	vec2 f = freed(wp.xz);
	float up = n.y + (vnoise(cellp * 2.5) - 0.5) * 0.7;
	c = mix(c, mix(moss, free_moss, f.x), smoothstep(0.62, 0.7, up) * 0.8);
	c *= sky_light(wp.xz, f.x);
	// Le pietre del Cerchio hanno un segno inciso che si accende quando sono libere.
	float mark = smoothstep(0.09, 0.05, abs(length(vec2(lp.x * 0.9, lp.y - 0.75)) - 0.32)) + smoothstep(0.08, 0.04, abs(lp.x)) * step(abs(lp.y - 0.75), 0.55);
	mark = clamp(mark, 0.0, 1.0) * standing;
	c = mix(c, rune * 1.3, mark * f.x * (0.75 + 0.25 * sin(clock * 3.0)));
	c = mix(c, c * 0.4, mark * (1.0 - f.x));
	c += vec3(0.3) * f.y;
	ALBEDO = aired(c, length(VERTEX), wp.xz);
}
