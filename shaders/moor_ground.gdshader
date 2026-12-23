shader_type spatial;
render_mode unshaded, fog_disabled;
#include "res://shaders/moor.gdshaderinc"
uniform float highest = 1.0;
uniform vec3 soil : source_color;
uniform vec3 grass_low : source_color;
uniform vec3 grass_high : source_color;
uniform vec3 path_color : source_color;
uniform vec3 free_low : source_color;
uniform vec3 free_high : source_color;
uniform vec3 free_bloom : source_color;
// Le pozze della Fonte: x, z, raggio.
uniform vec3 pools[3];
uniform vec3 pool_deep : source_color;
uniform vec3 pool_light : source_color;
varying vec3 wp;
varying float sun;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 p = wp.xz;
	float e = 0.5;
	float here = ground_at(p);
	VERTEX.y += here;
	wp.y += here;
	vec2 s = vec2(ground_at(p + vec2(e, 0)) - ground_at(p - vec2(e, 0)), ground_at(p + vec2(0, e)) - ground_at(p - vec2(0, e))) / (2.0 * e);
	sun = clamp(1.0 + dot(s, normalize(vec2(1.0, 0.6))) * 1.5, 0.5, 1.6);
}

void fragment() {
	// Pennellate a quadretti piccoli, come i fogli degli effetti.
	vec2 p = floor(wp.xz * 10.0) / 10.0;
	float n = fbm(p * 0.16);
	float m = fbm(p * 0.9 + 20.0);
	float grain = h21(p);
	float streak = vnoise(vec2(p.x * 2.4 + p.y * 0.6, p.y * 0.9) * 1.6);
	float k = n * 0.7 + m * 0.3 + (streak - 0.5) * 0.16;
	vec2 f = freed(p);
	vec3 low = mix(grass_low, free_low, f.x);
	vec3 high = mix(grass_high, free_high, f.x);
	vec3 c = mix(soil, low, smoothstep(0.33, 0.37, k));
	c = mix(c, mix(low, high, 0.5), smoothstep(0.46, 0.48, k));
	c = mix(c, high, smoothstep(0.57, 0.59, k) * 0.85);
	c = mix(c, free_bloom, f.x * step(0.80, grain) * smoothstep(0.42, 0.52, k) * 0.7);
	// Sentieri e prati battuti.
	vec2 worn = trodden(p) + (m - 0.5) * 2.6;
	float bare = max(smoothstep(0.0, -0.5, worn.x), smoothstep(0.5, -0.3, worn.y));
	c = mix(c, path_color * (0.88 + 0.22 * step(0.5, streak) - 0.12 * step(0.9, grain)), bare * 0.9);
	c *= 0.94 + 0.12 * grain;
	c *= sun * sky_light(p, f.x);
	// Le pozze calde: orlo chiaro, fondo scuro, anelli che si allargano.
	for (int i = 0; i < 3; i++) {
		if (pools[i].z <= 0.0) { continue; }
		float d = distance(p, pools[i].xy) + (m - 0.5) * 1.2;
		float ring = sin(d * 3.2 - clock * 2.4) * 0.5 + 0.5;
		vec3 water = mix(pool_deep, pool_light, step(0.86, ring) * 0.55 + smoothstep(pools[i].z * 0.55, pools[i].z, d) * 0.5);
		c = mix(c, water, step(d, pools[i].z));
		c = mix(c, path_color * 1.7, smoothstep(0.35, 0.2, abs(d - pools[i].z - 0.2)));
	}
	c += (free_bloom * 0.8 + 0.25) * f.y * 0.8;
	ALBEDO = aired(c, length(VERTEX), wp.xz);
}
