shader_type spatial;
render_mode unshaded;
// Pavimento segnaposto: una griglia che fa capire quanto ci si muove. Con un
// rilievo si alza sulle colline: più è alto più è chiaro, e i pendii prendono
// la luce da nord-ovest, dalla stessa parte delle ombre degli sprite.
#include "res://shaders/terrain.gdshaderinc"

uniform vec3 base_color : source_color = vec3(0.13, 0.15, 0.17);
uniform vec3 line_color : source_color = vec3(0.2, 0.23, 0.26);
uniform vec3 major_line_color : source_color = vec3(0.32, 0.36, 0.4);
uniform float cell_size = 1.0;
uniform float major_every = 5.0;
uniform float line_width = 0.04;
// Il colore della cima più alta e quanto è alta; quanto si vede la luce sui pendii.
uniform vec3 high_color : source_color = vec3(0.3, 0.38, 0.4);
uniform float highest = 1.0;
uniform float slope_light = 0.8;

const float SLOPE_REACH = 0.25;

varying vec3 world_pos;
varying float sun;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sun = 1.0;
	if (terrain_size > 0.0) {
		vec2 p = world_pos.xz;
		VERTEX.y += ground_at(p);
		world_pos.y += ground_at(p);
		vec2 slope = vec2(ground_at(p + vec2(SLOPE_REACH, 0.0)) - ground_at(p - vec2(SLOPE_REACH, 0.0)),
				ground_at(p + vec2(0.0, SLOPE_REACH)) - ground_at(p - vec2(0.0, SLOPE_REACH))) / (2.0 * SLOPE_REACH);
		sun = clamp(1.0 + dot(slope, normalize(vec2(1.0, 0.6))) * slope_light, 0.45, 1.6);
	}
}

float grid(vec2 p, float size, float width) {
	// Distanza dalla riga più vicina, con bordo ammorbidito.
	vec2 d = abs(fract(p / size + 0.5) - 0.5) * size;
	vec2 aa = fwidth(p);
	vec2 l = 1.0 - smoothstep(vec2(width * 0.5), vec2(width * 0.5) + aa, d);
	return max(l.x, l.y);
}

void fragment() {
	float minor = grid(world_pos.xz, cell_size, line_width);
	float major = grid(world_pos.xz, cell_size * major_every, line_width * 2.0);
	float up = clamp(world_pos.y / highest, 0.0, 1.0);
	vec3 color = mix(base_color, line_color, minor);
	color = mix(color, major_line_color, major);
	ALBEDO = (color + (high_color - base_color) * up) * sun;
}
