shader_type canvas_item;
// La pioggia del temporale, davanti alla camera: tre file di gocce oblique, le più lontane
// piccole e fitte. L'orologio è quello del gioco: nel Focus le gocce si fermano quasi.
uniform float clock = 0.0;
uniform float strength = 0.0;
uniform vec2 screen = vec2(1920.0, 1080.0);
uniform vec3 drop_color : source_color = vec3(0.72, 0.82, 1.0);
uniform float slant = 0.16;

float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

float drops(vec2 p, vec2 cell, float speed, float wide, float long, float seed) {
	p.x += p.y * slant;
	float column = floor(p.x / cell.x);
	float shift = h21(vec2(column, seed));
	float y = p.y / cell.y - clock * speed * (0.85 + 0.3 * shift) + shift * 17.0;
	float row = floor(y);
	float pick = h21(vec2(column + 0.5, row + seed));
	float at = (0.2 + 0.6 * h21(vec2(column, row * 1.7 + seed))) * cell.x;
	float across = abs(p.x - column * cell.x - at);
	float along = fract(y);
	return step(0.52, pick) * step(across, wide) * smoothstep(0.0, long, along) * step(along, long);
}

void fragment() {
	vec2 p = UV * screen;
	float rain = drops(p, vec2(46.0, 420.0), 4.2, 1.1, 0.26, 1.0) * 0.55;
	rain += drops(p, vec2(30.0, 300.0), 3.4, 0.8, 0.22, 5.0) * 0.38;
	rain += drops(p, vec2(19.0, 210.0), 2.7, 0.6, 0.2, 9.0) * 0.24;
	COLOR = vec4(drop_color, min(rain, 0.6) * strength);
}
