shader_type spatial;
render_mode unshaded, cull_back;
// Le maschere del Coro (MultiMesh, uno per espressione). Ognuna ha i suoi numeri: INSTANCE_CUSTOM.x =
// bocca (parte intera, da 0 a 64) e occhi (il resto, da 0 a 1: 0,5 = come sempre); yzw = da dove esce il
// suo cappuccio, nel suo spazio. COLOR = di che colore è tinta, e quanto (a); con a = 0, quanta luce prende.
// UV2 = di quanto si sposta un punto a bocca spalancata; oltre 50 è del cappuccio (tools/choir_faces.py).

#include "res://shaders/choir_light.gdshaderinc"

uniform sampler2D cloth : source_color, filter_nearest_mipmap;
uniform vec3 eye_boost = vec3(1.0);

varying flat float gaze;
varying flat vec4 dye;
varying float hood;

void vertex() {
	gaze = fract(INSTANCE_CUSTOM.x) * 2.0;
	dye = COLOR;
	hood = 0.0;
	if (UV2.x > 50.0) {
		hood = 1.0;
		VERTEX += INSTANCE_CUSTOM.yzw * clamp(UV2.x - 100.0, 0.0, 1.0);
	} else {
		VERTEX.xy += UV2 * floor(INSTANCE_CUSTOM.x) / 64.0;
	}
}

void fragment() {
	vec4 paint = texture(cloth, UV);
	// Il pezzo che manca a quella rotta.
	if (paint.a < 0.2) {
		discard;
	}
	float glows = (1.0 - step(0.75, paint.a)) * step(paint.g * 3.0, paint.r);
	// Senza tinta (a = 0) il colore è la luce che prende.
	vec3 base = paint.rgb * mix(dye.rgb, vec3(1.0), max(step(0.01, dye.a), hood));
	base = mix(base, pow(dot(paint.rgb, vec3(0.34)), 1.5) * dye.rgb * 2.1, dye.a * (1.0 - glows) * (1.0 - hood));
	vec3 lit = choir_lit(base, normalize(NORMAL), normalize(VIEW), VIEW_MATRIX);
	// Accendendosi cresce solo il rosso: gli occhi non diventano mai gialli o bianchi.
	vec3 eye = paint.rgb * eye_boost * vec3(gaze, min(gaze, 1.0), min(gaze, 1.0));
	ALBEDO = mix(lit, eye, glows);
}
