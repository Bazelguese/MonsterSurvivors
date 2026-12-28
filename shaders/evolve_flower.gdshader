// I fiori di luce: sbocciano dove passa il cerchio, dondolano, e alla fine si richiudono.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float clock = 0.0;
// Fin dove è arrivato il cerchio (unità) e quanto sono già richiusi (0-1).
uniform float ring = 0.0;
uniform float gone = 0.0;
uniform vec3 stem : source_color = vec3(0.45, 0.62, 0.3);
uniform vec3 middle : source_color = vec3(1.0, 0.75, 0.3);

varying flat vec3 tint;

void vertex() {
	// x = quanto è lontano dal mostro, y = a caso; il colore del fiore è quello della copia.
	float since = ring - INSTANCE_CUSTOM.x;
	float grown = smoothstep(0.0, 0.7, since) * (1.0 + 0.35 * exp(-max(since - 0.7, 0.0) * 3.0) * step(0.7, since));
	grown *= 1.0 - smoothstep(INSTANCE_CUSTOM.y * 0.6, INSTANCE_CUSTOM.y * 0.6 + 0.4, gone);
	tint = COLOR.rgb;
	VERTEX *= grown;
	VERTEX.x += sin(clock * 2.2 + INSTANCE_CUSTOM.y * 20.0) * 0.12 * VERTEX.y;
}

void fragment() {
	// UV.x: 0 = gambo, 0.5 = cuore, 1 = petalo; UV.y sfuma il petalo verso il centro.
	vec3 color = UV.x < 0.25 ? stem : UV.x < 0.75 ? middle : mix(tint * 0.78, tint, UV.y);
	ALBEDO = color;
}
