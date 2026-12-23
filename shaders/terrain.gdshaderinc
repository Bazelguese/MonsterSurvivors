// La quota del terreno in un punto del mondo (docs/PIANO_RILIEVO.md, passo C4).
// I numeri li mette TerrainData.teach, dalla stessa tabella che usano i sistemi:
// chi cammina e chi disegna sono sempre d'accordo. terrain_size a zero = piatto,
// maggiore di zero = c'è rilievo (è il lato più lungo).
uniform sampler2D terrain_map : filter_linear, repeat_disable;
uniform float terrain_size = 0.0;
// Il rettangolo coperto: x, z, larghezza, profondità.
uniform vec4 terrain_rect = vec4(0.0, 0.0, 1.0, 1.0);
// Quanti punti ha la tabella lungo x e lungo z.
uniform vec2 terrain_grid = vec2(2.0);
// Fuori dal rettangolo: 1 = la quota del bordo più vicino, 0 = zero.
uniform float terrain_clamp = 0.0;

float ground_at(vec2 p) {
	if (terrain_size <= 0.0) {
		return 0.0;
	}
	vec2 at = (p - terrain_rect.xy) / terrain_rect.zw;
	vec2 inside = clamp(at, 0.0, 1.0);
	if (terrain_clamp < 0.5 && at != inside) {
		return 0.0;
	}
	return textureLod(terrain_map, (inside * (terrain_grid - 1.0) + 0.5) / terrain_grid, 0.0).r;
}
