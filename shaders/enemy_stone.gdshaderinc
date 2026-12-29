// La pietra di Gatekeeper, in comune fra l'orda e i corpi con le ossa. Va dopo corruption.gdshaderinc.

const vec3 STONE_DARK = vec3(0.3, 0.235, 0.165);
const vec3 STONE_LIGHT = vec3(0.98, 0.87, 0.66);
// Quanti quadretti per lato: come i pixel del disegno.
const float STONE_GRAIN = 64.0;

// Chi è diventato di pietra (Gatekeeper): il disegno vero in quattro toni d'arenaria, con le
// crepe. Gli occhi restano rossi, come in ogni nemico.
vec3 stone(vec2 uv, float layer, vec4 texel, vec2 anchor) {
	float lum = dot(texel.rgb, CORRUPTION_LUMA) - dot(uv - 0.5, vec2(-0.5, 0.7)) * 0.45 + 0.2;
	vec2 grain = floor(uv * STONE_GRAIN);
	lum += (corruption_hash(grain) - 0.5) * 0.1;
	float tone = floor(clamp(lum, 0.0, 0.999) * 4.0) / 3.0;
	vec3 color = mix(STONE_DARK, STONE_LIGHT, tone);
	float crack = abs(corruption_noise((grain / STONE_GRAIN) * 4.5 + floor(anchor * 3.0)) - 0.5);
	color = mix(color, STONE_DARK * 0.55, 1.0 - step(0.028, crack));
	return CORRUPTION_EYE(uv, layer) > 0.5 ? eye_color : color;
}
