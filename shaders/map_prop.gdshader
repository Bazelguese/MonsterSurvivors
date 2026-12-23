shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/map_common.gdshaderinc"
#include "res://shaders/map_prop.gdshaderinc"
// Gli oggetti disegnati della mappa: ciuffi secchi, rami, sterpi, ossa. Il foglio
// porta il colore di ogni oggetto sotto una luce bianca, coi suoi tre toni e il
// contorno; qui lo tinge la luce dell'atmosfera, e dove il terreno è nell'ombra
// cotta di pareti e rocce scurisce quanto scurisce lui. Nessuna luce di Godot.
// Ritagliati come gli sprite delle creature: un pixel c'è o non c'è.

uniform vec2 sheet_cells = vec2(1.0);

// --- L'atmosfera (li mette MapProps a ogni cambio) ---
uniform vec3 light_color : source_color = vec3(0.5);
uniform vec3 mid_color : source_color = vec3(0.3);
uniform vec3 shade_color : source_color = vec3(0.15);
uniform vec3 fog_color : source_color = vec3(0.2);
uniform float fog_density = 0.0;

group_uniforms luce;
// La luce che tinge gli oggetti: quella del sole (il tono in luce dell'atmosfera,
// per light_gain) più quella che rimbalza dal terreno (il tono di mezzo, per
// fill_gain).
uniform float light_gain = 1.0;
uniform float fill_gain = 1.0;
// Quanto vale il blu della luce cotta (unità), e di quanto un punto può stare sotto
// il filo dell'ombra ed essere ancora al sole.
uniform float shade_ceiling = 5.0;
uniform float shade_bias = 0.05;

group_uniforms foschia;
// Come il terreno (shaders/map_terrain.gdshader).
uniform float fog_start = 26.0;
uniform float fog_top = -3.0;
uniform float fog_depth_gain = 12.0;

varying vec2 sheet_uv;
// Il punto a terra sotto questo pixel (x, z), la sua quota, e quanto il pixel gli
// sta sopra.
varying vec4 stand;

void vertex() {
	vec4 point = prop_point(UV, INSTANCE_CUSTOM, COLOR, MODEL_MATRIX);
	float ground = map_ground_at(point.xy);
	// La base segue il terreno: su un pendio nessun angolo resta sollevato.
	VERTEX = vec3(point.x, ground, point.y) + MODEL_MATRIX[0].xyz * point.w + MODEL_MATRIX[1].xyz * point.z;
	sheet_uv = prop_sheet_uv(UV, INSTANCE_CUSTOM, COLOR, sheet_cells);
	stand = vec4(point.xy, ground, point.z);
}

void fragment() {
	vec4 paint = texture(sheet, sheet_uv);
	// Al sole o nell'ombra cotta, come il terreno ai suoi piedi; chi spunta sopra
	// il filo dell'ombra è al sole.
	vec3 baked = smooth_sample(light_map, (stand.xy - map_rect.xy) / map_rect.zw).rgb;
	float sunlit = max(cut(0.5, baked.r), cut(baked.b * shade_ceiling, stand.w + shade_bias));
	vec3 lit = (light_color * light_gain + mid_color * fill_gain)
			* mix(shade_color / max(mid_color, vec3(1e-4)), vec3(1.0), sunlit);
	float clear = fog_clear(fog_density, length(VERTEX), fog_start, stand.z, fog_top, fog_depth_gain);
	ALBEDO = mix(fog_color, paint.rgb * lit, clear);
	ALPHA = paint.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
