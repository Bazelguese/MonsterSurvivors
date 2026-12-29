shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, blend_mix, depth_draw_never, depth_test_inverted;
// La sagoma viola, con gli occhi rossi, di un élite col suo corpo di ossa (shaders/elite_body.gdshader)
// quando la mappa lo copre: stesse regole di shaders/figure_silhouette.gdshader, colore e occhi di
// shaders/enemy_silhouette.gdshader. La mette EliteBody come seconda passata del corpo.
// In vertex() la posizione non si tocca: il perché è in figure_silhouette.gdshader.
stencil_mode read, write, compare_less, 1;

#include "res://shaders/map_cover.gdshaderinc"

uniform sampler2D sprite : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D whole : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D eyes : hint_default_black, filter_linear_mipmap, repeat_disable;
#include "res://shaders/rig_front.gdshaderinc"
uniform vec3 eye_color : source_color = vec3(1.0, 0.1, 0.08);
uniform vec4 flat_color : source_color = vec4(1.0);
uniform float margin = 0.0;
uniform bool shown = true;

// Come nella sagoma dell'orda: da quanto in su la maschera è occhio.
const float EYE_FROM = 0.3;

varying vec3 own_spot;
varying flat float nearer;

void vertex() {
	float away = -(VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).z;
	nearer = 1.0 - margin / max(away, margin * 2.0);
	own_spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 texel = texture(sprite, UV);
	if (!shown || texel.a < 0.5 || is_buried(own_spot)) {
		discard;
	}
	DEPTH = nearer_depth(VERTEX, nearer, PROJECTION_MATRIX);
	ALBEDO = flat_color.rgb;
	ALPHA = flat_color.a;
	if (texture(eyes, UV2).r > EYE_FROM && is_front(texel.rgb, UV2) > 0.5) {
		ALBEDO = eye_color;
		ALPHA = 1.0;
	}
}
