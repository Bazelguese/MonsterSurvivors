shader_type spatial;
render_mode unshaded, cull_disabled;
// La stoffa del Coro: si vede da tutte e due le parti, perché gli stracci sono un telo solo.

#include "res://shaders/choir_light.gdshaderinc"

// Il volto grande che si butta avanti: il dietro del cappuccio resta piantato dov'era (rooted, nello spazio di
// adesso), quanto lo dice UV2.x (tools/choir_giant.py), e la stoffa in mezzo si allunga.
uniform mat4 rooted = mat4(1.0);
uniform bool is_rooted = false;
// Quanto è scura vista da dentro.
uniform float inside = 1.0;
uniform sampler2D cloth : source_color, filter_nearest_mipmap;

varying vec3 burst;

void vertex() {
	if (is_rooted) {
		VERTEX = mix(VERTEX, (rooted * vec4(VERTEX, 1.0)).xyz, UV2.x);
	}
	burst = light_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz);
}

void fragment() {
	if (choir_gone(FRAGCOORD.xy, VERTEX, VIEW_MATRIX)) {
		discard;
	}
	vec3 paint = texture(cloth, UV).rgb * (FRONT_FACING ? 1.0 : inside);
	ALBEDO = choir_shown(choir_lit(paint, normalize(NORMAL), normalize(VIEW), VIEW_MATRIX), paint, burst, VERTEX, VIEW_MATRIX);
}
