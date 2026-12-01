shader_type spatial;
render_mode unshaded;
// Pavimento segnaposto: una griglia che fa capire quanto ci si muove.

uniform vec3 base_color : source_color = vec3(0.13, 0.15, 0.17);
uniform vec3 line_color : source_color = vec3(0.2, 0.23, 0.26);
uniform vec3 major_line_color : source_color = vec3(0.32, 0.36, 0.4);
uniform float cell_size = 1.0;
uniform float major_every = 5.0;
uniform float line_width = 0.04;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
	vec3 color = mix(base_color, line_color, minor);
	ALBEDO = mix(color, major_line_color, major);
}
