shader_type spatial;
render_mode unshaded, cull_disabled;
// Le maschere del Coro (MultiMesh, uno per espressione). Ognuna ha i suoi numeri: INSTANCE_CUSTOM.x =
// bocca (parte intera, da 0 a 64) e occhi (il resto, da 0 a 1: 0,5 = come sempre); yzw = da dove esce il
// braccio che la regge, nel suo spazio. COLOR = quanta luce prende; con a da 2 in su, di che
// colore è tinta. Il resto di a (0-1) è dove sta il gomito (choir_arm).
// UV2 = di quanto si sposta un punto a bocca spalancata; 100 = la mano; da 200 (polso) a
// 201 (spalla) = il braccio, che qui prende posto, gomito e verso (tools/choir_faces.py, held).

#include "res://shaders/choir_light.gdshaderinc"
#include "res://shaders/choir_arm.gdshaderinc"

uniform sampler2D cloth : source_color, filter_nearest_mipmap;
uniform vec3 eye_boost = vec3(1.0);
// Quanto prende colore una maschera tinta.
uniform float dyed = 0.9;

varying flat float gaze;
varying vec4 dye;
varying float limb;
varying vec3 burst;

void vertex() {
	gaze = fract(INSTANCE_CUSTOM.x) * 2.0;
	dye = vec4(COLOR.rgb, step(2.0, COLOR.a) * dyed);
	limb = step(50.0, UV2.x);
	if (UV2.x > 150.0) {
		dye.rgb *= choir_in_dark(UV2.x, INSTANCE_CUSTOM.x);
		choir_arm(VERTEX, NORMAL, UV2, INSTANCE_CUSTOM.yzw, mod(COLOR.a, 2.0), INSTANCE_CUSTOM.x, MODEL_MATRIX);
	} else if (limb < 0.5) {
		VERTEX.xy += UV2 * floor(INSTANCE_CUSTOM.x) / 64.0;
	}
	burst = light_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xz);
}

void fragment() {
	vec4 paint = texture(cloth, UV);
	// Il pezzo che manca a quella rotta.
	if (paint.a < 0.2 || choir_gone(FRAGCOORD.xy, VERTEX, VIEW_MATRIX)) {
		discard;
	}
	float glows = (1.0 - step(0.75, paint.a)) * step(paint.g * 3.0, paint.r);
	// Senza tinta (a = 0) il colore è la luce che prende.
	// Dentro è cavo e nero: si vede da dietro, e dal pezzo che manca.
	if (!FRONT_FACING) {
		paint = vec4(0.012, 0.010, 0.016, 1.0);
		glows = 0.0;
	}
	vec3 base = paint.rgb * mix(dye.rgb, vec3(1.0), step(0.01, dye.a));
	base = mix(base, pow(dot(paint.rgb, vec3(0.34)), 1.5) * dye.rgb * 2.1, dye.a * (1.0 - glows) * (1.0 - limb));
	vec3 lit = choir_lit(base, normalize(NORMAL), normalize(VIEW), VIEW_MATRIX);
	// Accendendosi cresce solo il rosso: gli occhi non diventano mai gialli o bianchi.
	vec3 eye = paint.rgb * eye_boost * vec3(gaze * eye_glow, min(gaze, 1.0), min(gaze, 1.0));
	ALBEDO = choir_shown(mix(lit, eye, glows), base, burst * (1.0 - glows), VERTEX, VIEW_MATRIX);
}
