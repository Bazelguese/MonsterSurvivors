shader_type spatial;
render_mode unshaded;
// PROVA delle colline: la griglia del pavimento, alzata sul rilievo. Più è
// alto più è chiaro; i pendii hanno la luce da una parte sola, le pareti che
// non si salgono un colore loro.
#include "res://shaders/hills_height.gdshaderinc"

uniform vec3 low_color : source_color = vec3(0.13, 0.15, 0.17);
uniform vec3 high_color : source_color = vec3(0.3, 0.38, 0.4);
uniform vec3 wall_color : source_color = vec3(0.36, 0.27, 0.22);
uniform float highest = 3.0;
uniform float wall_slope = 0.84;  // tangente della pendenza che non si sale
uniform float line_width = 0.04;

varying vec3 world_pos;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += ground_at(world.xz);
	world_pos = world;
}

float grid(vec2 p, float size, float width) {
	vec2 d = abs(fract(p / size + 0.5) - 0.5) * size;
	vec2 aa = fwidth(p);
	vec2 l = 1.0 - smoothstep(vec2(width * 0.5), vec2(width * 0.5) + aa, d);
	return max(l.x, l.y);
}

void fragment() {
	vec2 p = world_pos.xz;
	float e = 0.2;
	vec2 slope = vec2(ground_at(p + vec2(e, 0.0)) - ground_at(p - vec2(e, 0.0)),
			ground_at(p + vec2(0.0, e)) - ground_at(p - vec2(0.0, e))) / (2.0 * e);
	float up = clamp(ground_at(p) / highest, 0.0, 1.0);
	vec3 color = mix(low_color, high_color, up);
	color = mix(color, wall_color, smoothstep(wall_slope * 0.9, wall_slope * 1.1, length(slope)));
	// Il sole viene da nord-ovest, come le ombre degli sprite.
	color *= clamp(1.0 + dot(slope, normalize(vec2(1.0, 0.6))) * 0.8, 0.45, 1.6);
	float lines = max(grid(p, 1.0, line_width) * 0.35, grid(p, 5.0, line_width * 2.0) * 0.8);
	ALBEDO = color * (1.0 + lines);
}
