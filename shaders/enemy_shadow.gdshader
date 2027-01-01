shader_type spatial;
// Le ombre a terra dei nemici. Usa lo stesso MultiMesh dell'orda (le stesse
// istanze, senza conti in più per il gioco): qui ogni riquadro viene steso
// sul terreno a forma di ombra, con la stessa posa dello sprite.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/enemy_anim.gdshaderinc"
#include "res://shaders/shadow_cast.gdshaderinc"

uniform sampler2DArray sprites : filter_linear_mipmap;

varying vec4 look;
varying vec4 tint;

void vertex() {
	look = INSTANCE_CUSTOM;
	tint = COLOR;
	vec3 posed = VERTEX;
	if (COLOR.a < 0.99) {
		posed = enemy_pose(VERTEX, COLOR, INSTANCE_CUSTOM, MODEL_MATRIX, INSTANCE_ID);
	}
	vec3 world = (MODEL_MATRIX * vec4(posed, 1.0)).xyz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(shadow_point(world, 0.0), 1.0)).xyz;
}

void fragment() {
	// Solo i segni: l'ombra la fa il corpo con le ossa.
	if (tint.a < 0.99 && tint.g < 0.0) {
		discard;
	}
	if (tint.a < 0.99) {
		// La sagoma dello sprite, specchiata come lui.
		float layer = floor(tint.a * POSE_LAYERS_SCALE + 0.5) - 1.0;
		float u = look.r > 0.5 ? 1.0 - UV.x : UV.x;
		if (texture(sprites, vec3(u, UV.y, layer)).a < 0.5) {
			discard;
		}
	} else if (length(UV * 2.0 - 1.0) > 1.0) {
		discard;
	}
	ALBEDO = shadow_color.rgb;
	ALPHA = shadow_color.a;
}
