shader_type canvas_item;
// L'immagine di una scena girata dietro una schermata (HubFilm): la lampada che manca un colpo, il lato delle
// scritte più scuro, a gradini retinati come lo smalto, e la frustata da un posto all'altro (smear).

uniform float lamp : hint_range(0.0, 1.0) = 1.0;
uniform float shade : hint_range(0.0, 1.0) = 0.7;
// Di quanto si striscia l'immagine di lato, in parti dello schermo.
uniform float smear = 0.0;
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
	vec3 seen = texture(TEXTURE, UV).rgb;
	if (abs(smear) > 0.0005) {
		// Strisce alte come i quadretti, lunghe quanto la telecamera è svelta.
		float row = (cell.y + 0.5) / cells.y;
		seen = vec3(0.0);
		for (int k = 0; k < 16; k++) {
			float off = (float(k) + bayer(cell) - 8.0) / 16.0 * smear;
			seen += texture(TEXTURE, vec2(clamp(UV.x + off, 0.002, 0.998), mix(UV.y, row, 0.7))).rgb;
		}
		seen /= 16.0;
	}
	COLOR = vec4(seen * (1.0 - dark * 0.8) * lamp, 1.0);
}
