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
// Le pozze: x, z, raggio, e com'è: 0 acqua, sotto zero acqua che bolle, 1 fango, 2 fango secco.
uniform vec4 pools[9];
uniform vec3 pool_deep : source_color;
uniform vec3 pool_light : source_color;
uniform vec3 mud_deep : source_color;
uniform vec3 mud_light : source_color;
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
	for (int i = 0; i < 9; i++) {
		if (distance(p, pools[i].xy) > pools[i].z + 2.0) { continue; }
		float d = distance(p, pools[i].xy) + (m - 0.5) * 1.2;
		float mud = clamp(pools[i].w, 0.0, 1.0);
		float dry = clamp(pools[i].w - 1.0, 0.0, 1.0);
		float boil = clamp(-pools[i].w, 0.0, 1.0);
		float ring = sin(d * 3.2 - clock * (2.4 + 9.0 * step(0.01, boil))) * 0.5 + 0.5;
		vec3 water = mix(mix(pool_deep, mud_deep, mud), mix(pool_light, mud_light, mud), step(0.86, ring) * 0.55 + smoothstep(pools[i].z * 0.55, pools[i].z, d) * 0.5);
		// Il fango gorgoglia: bolle tonde che si gonfiano e scoppiano.
		vec2 nest = floor(p / 1.3);
		float swell = fract(h21(nest) + clock * 0.35);
		float bubble = distance(p, (nest + 0.3 + 0.4 * vec2(h21(nest + 3.0), h21(nest + 5.0))) * 1.3) - swell * 0.5;
		water = mix(water, mud_light * 1.25, mud * step(abs(bubble), 0.09) * step(swell, 0.85));
		// L'acqua che bolle: schiuma bianca, sempre più fitta.
		water = mix(water, vec3(0.92, 1.0, 1.0), step(1.0 - boil * 0.32, h21(floor(p * 3.5) + floor(clock * 7.0))) * step(0.01, boil));
		// Il fango secco: chiaro, a placche spaccate.
		vec2 slab = p * 0.9 + vec2(vnoise(p * 1.3), vnoise(p * 1.3 + 8.0)) * 0.9;
		float crack = min(abs(fract(slab.x) - 0.5), abs(fract(slab.y + floor(slab.x + 0.5) * 0.5) - 0.5));
		water = mix(water, mix(mud_deep * 0.6, path_color * 1.25, step(0.07, crack)), dry);
		c = mix(c, water, step(d, pools[i].z));
		c = mix(c, mix(path_color * 1.7, mud_deep * 0.7, mud), smoothstep(0.35, 0.2, abs(d - pools[i].z - 0.2)));
	}
	c += (free_bloom * 0.8 + 0.25) * f.y * 0.8;
	ALBEDO = aired(c, length(VERTEX), wp.xz);
}
