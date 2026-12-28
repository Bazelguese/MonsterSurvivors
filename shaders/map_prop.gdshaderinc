// Quello che gli oggetti disegnati della mappa (map_prop.gdshader) e la loro ombra
// (map_prop_shadow.gdshader) hanno in comune: dove sta ogni punto del cartoncino.
// Un oggetto è un riquadro girato come la camera (lo gira MapProps, mai un
// billboard), coi piedi sul terreno; il suo disegno è una casella del foglio.

#include "res://shaders/parted.gdshaderinc"

// Il foglio coi disegni, e in quante caselle è diviso (colonne, righe).
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
// Le quote del terreno, un punto per ogni altezza della mappa (le mette MapProps).
uniform sampler2D ground_map : filter_linear, repeat_disable;
// La luce cotta della mappa: rosso = sole (sopra 0.5) o ombra; blu = fin dove
// l'ombra arriva in alto sopra il terreno (1 = shade_ceiling unità).
uniform sampler2D light_map : filter_linear, repeat_disable;
// Il terreno nel mondo: x e z dell'angolo nord-ovest, larghezza, profondità.
uniform vec4 map_rect = vec4(0.0, 0.0, 1.0, 1.0);

group_uniforms vento;
// Il vento piega chi è fatto d'erba: di quanto si sposta di lato (unità) un punto
// alto sway_tall; più in basso meno, ai piedi niente.
uniform float sway_reach = 0.0;
uniform float sway_tall = 0.4;
// Due onde insieme: quante volte va e viene ognuna in un giro dell'orologio
// (numeri interi, così a fine giro il disegno torna uguale).
uniform vec2 sway_beats = vec2(1.0, 2.0);
// La folata corre sulla mappa: di quanto è in ritardo un oggetto, in giri
// dell'onda, per ogni unità di x e di z.
uniform vec2 sway_wind = vec2(0.0);
// A che punto del giro è l'orologio del gioco, da 0 a 1 (lo mette MapProps: è il
// tempo del gioco, quello dell'acqua, mai quello del motore).
uniform float sway_turn = 0.0;

const float FULL_TURN = 6.2831853;

// La quota del terreno in un punto (x, z): la stessa di MapShape.height_at.
float map_ground_at(vec2 spot) {
	vec2 size = vec2(textureSize(ground_map, 0));
	return textureLod(ground_map, ((spot - map_rect.xy) / map_rect.zw * (size - 1.0) + 0.5) / size, 0.0).r;
}

// Un punto del cartoncino. `uv` dice dove sta nel riquadro (0-1, v dall'alto);
// `shape` (INSTANCE_CUSTOM) = casella del foglio (colonna, riga), larghezza e
// altezza del riquadro in unità; `pose` (COLOR) = specchiato, quanto lo muove il
// vento. Restituisce il punto a terra sotto di lui (x, z), quanto gli sta sopra
// lungo il cartoncino, e di quanto il vento lo sposta di lato.
vec4 prop_point(vec2 uv, vec4 shape, vec4 pose, mat4 model) {
	vec2 feet = model[3].xz;
	float grown = parted_at(feet);
	float aside = (uv.x - 0.5) * shape.z * grown;
	float high = (1.0 - uv.y) * shape.w * grown;
	float late = dot(feet, sway_wind);
	float wave = 0.7 * sin(FULL_TURN * (sway_turn * sway_beats.x - late))
			+ 0.3 * sin(FULL_TURN * (sway_turn * sway_beats.y - late * 2.3));
	float bent = high / sway_tall;
	return vec4(feet + model[0].xz * aside, high, pose.g * sway_reach * bent * bent * wave);
}

// Dove leggere il foglio per quel punto.
vec2 prop_sheet_uv(vec2 uv, vec4 shape, vec4 pose, vec2 cells) {
	return (shape.xy + vec2(pose.r > 0.5 ? 1.0 - uv.x : uv.x, uv.y)) / cells;
}
