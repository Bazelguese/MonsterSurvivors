shader_type canvas_item;
// L'immagine della sartoria nel guardaroba: la lampada che manca un colpo e il lato delle scritte più scuro,
// a gradini retinati come lo smalto.

uniform float lamp : hint_range(0.0, 1.0) = 1.0;
uniform float shade : hint_range(0.0, 1.0) = 0.7;
uniform vec2 cells = vec2(640.0, 360.0);

float bayer(vec2 cell) {
	ivec2 p = ivec2(mod(cell, 4.0));
	int order[16] = {0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5};
	return (float(order[p.y * 4 + p.x]) + 0.5) / 16.0;
}

void fragment() {
	vec2 cell = floor(UV * cells);
	vec2 at = (cell + 0.5) / cells;
	float dark = smoothstep(0.42, 0.78, at.x) * shade;
	dark = floor(dark * 5.0 + bayer(cell)) / 5.0;
	COLOR = vec4(texture(TEXTURE, UV).rgb * (1.0 - dark * 0.8) * lamp, 1.0);
}
