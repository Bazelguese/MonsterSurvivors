shader_type spatial;
render_mode unshaded, fog_disabled, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, world_vertex_coords;
#include "res://shaders/map_common.gdshaderinc"
#include "res://shaders/map_prop.gdshaderinc"
// L'ombra a terra degli oggetti disegnati della mappa. Usa lo stesso MultiMesh
// degli oggetti: qui ogni riquadro viene steso sul terreno, e la sagoma del
// disegno cade dalla parte in cui cadono le ombre di mostri e nemici.

uniform vec2 sheet_cells = vec2(1.0);
// Come le ombre degli sprite (data/config/sprite_shade.tres; li mette MapProps): di
// quanto si sposta l'ombra sul terreno (x, z) per ogni unità di altezza, il colore
// (l'alfa dice quanto è scura), e a che altezza sta sopra il terreno.
uniform vec2 shadow_reach = vec2(0.5, 0.3);
uniform vec4 shadow_color : source_color = vec4(0.0, 0.0, 0.0, 0.3);
uniform float ground_height = 0.02;
// Dove il terreno è già nell'ombra cotta di pareti e rocce, di un'altra ombra
// resta solo questa parte (0-1).
uniform float shade_share = 0.4;

// --- La foschia (la mette MapProps a ogni cambio di atmosfera) ---
uniform float fog_density = 0.0;
group_uniforms foschia;
uniform float fog_start = 26.0;
uniform float fog_top = -3.0;
uniform float fog_depth_gain = 12.0;

varying vec2 sheet_uv;
varying vec3 world_position;

void vertex() {
	vec4 point = prop_point(UV, INSTANCE_CUSTOM, COLOR, MODEL_MATRIX);
	// L'ombra di un punto alto `point.z` cade più in là, sul terreno che trova lì.
	vec2 spot = point.xy + MODEL_MATRIX[0].xz * point.w + shadow_reach * point.z;
	VERTEX = vec3(spot.x, map_ground_at(spot) + ground_height, spot.y);
	sheet_uv = prop_sheet_uv(UV, INSTANCE_CUSTOM, COLOR, sheet_cells);
	world_position = VERTEX;
}

void fragment() {
	if (texture(sheet, sheet_uv).a < 0.5) {
		discard;
	}
	float sunlit = cut(0.5, smooth_sample(light_map, (world_position.xz - map_rect.xy) / map_rect.zw).r);
	float clear = fog_clear(fog_density, length(VERTEX), fog_start, world_position.y, fog_top,
			fog_depth_gain);
	ALBEDO = shadow_color.rgb;
	ALPHA = shadow_color.a * mix(shade_share, 1.0, sunlit) * clear;
}
