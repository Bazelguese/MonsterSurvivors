// La quota del terreno in un punto del mondo (docs/PIANO_RILIEVO.md, passo C4).
// I numeri li mette TerrainData.teach, dalla stessa tabella che usano i sistemi:
// chi cammina e chi disegna sono sempre d'accordo. terrain_size a zero = piatto.
uniform sampler2D terrain_map : filter_linear, repeat_disable;
uniform float terrain_size = 0.0;
uniform float terrain_cells = 1.0;

float ground_at(vec2 p) {
	if (terrain_size <= 0.0) {
		return 0.0;
	}
	vec2 at = p / terrain_size + 0.5;
	if (any(lessThan(at, vec2(0.0))) || any(greaterThan(at, vec2(1.0)))) {
		return 0.0;
	}
	return textureLod(terrain_map, (at * terrain_cells + 0.5) / (terrain_cells + 1.0), 0.0).r;
}
