shader_type spatial;
render_mode unshaded, cull_back;
// Le maschere del Coro, tutte in un disegno solo (MultiMesh). Ognuna ha i suoi numeri:
// INSTANCE_CUSTOM = quanto è aperta la bocca (0-1), quanto brillano gli occhi (1 = come sempre),
// quanto è tinta (0-1), un numero a caso. COLOR = di che colore è tinta.

#include "res://shaders/choir_light.gdshaderinc"

uniform sampler2D cloth : source_color, filter_nearest_mipmap;
uniform vec3 eye_boost = vec3(1.0);
// La bocca, nelle misure della maschera: quanto in basso, mezza larghezza e mezza altezza da chiusa e
// da spalancata (x, y e z, w), e quanto è grande un suo pixel.
uniform float mouth_at = -0.255;
uniform vec4 mouth_half = vec4(0.078, 0.009, 0.062, 0.125);
uniform float mouth_pixel = 0.006;

varying vec3 place;
varying float front;
varying flat vec4 own;
varying flat vec3 dye;

void vertex() {
	place = VERTEX;
	front = NORMAL.z;
	own = INSTANCE_CUSTOM;
	dye = COLOR.rgb;
}

void fragment() {
	vec4 paint = texture(cloth, UV);
	float glows = 1.0 - step(0.75, paint.a);
	vec3 base = paint.rgb;
	if (front > 0.0) {
		vec2 at = (floor(place.xy / mouth_pixel) + 0.5) * mouth_pixel;
		vec2 half_size = mix(mouth_half.xy, mouth_half.zw, own.x);
		// Chiusa, la linea scende appena ai lati; aprendosi il mento resta fermo e la bocca va giù poco.
		float down = mouth_at - 0.035 * own.x + mix(1.4, 0.0, own.x) * -at.x * at.x;
		vec2 q = vec2(at.x, at.y - down) / half_size;
		float inside = dot(q, q);
		base = mix(base, base * 0.68, (1.0 - step(1.55, inside)) * own.x);
		base = mix(base, vec3(0.004, 0.002, 0.005), 1.0 - step(1.0, inside));
	}
	base = mix(base, dot(base, vec3(0.34)) * dye * 1.7, own.z * (1.0 - glows));
	vec3 lit = choir_lit(base, normalize(NORMAL), normalize(VIEW), VIEW_MATRIX);
	// Accendendosi cresce solo il rosso: gli occhi non diventano mai gialli o bianchi.
	vec3 eye = paint.rgb * eye_boost * vec3(own.y, min(own.y, 1.0), min(own.y, 1.0));
	ALBEDO = mix(lit, eye, glows);
}
