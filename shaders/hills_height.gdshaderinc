// PROVA delle colline (docs/PIANO_MAPPA3D.md, passo T3): la quota del terreno
// in un punto del mondo. La mette HillsTerrain, dallo stesso rilievo che usano
// i conti del gioco: chi cammina e chi disegna sono sempre d'accordo.
uniform sampler2D terrain_map : filter_linear, repeat_disable;
uniform float terrain_size = 80.0;
uniform float terrain_cells = 320.0;

float ground_at(vec2 p) {
	vec2 at = (p / terrain_size + 0.5) * terrain_cells;
	return textureLod(terrain_map, (at + 0.5) / (terrain_cells + 1.0), 0.0).r;
}
