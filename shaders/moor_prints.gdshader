// Le impronte che partono dai piedi del domatore (ZonesTracksView): il foglio art/moor/prints.png,
// un quadretto per linea, posato sul terreno. INSTANCE_CUSTOM.x = quanto è lontano dall'inizio.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/moor.gdshaderinc"
uniform sampler2D sheet : filter_nearest, repeat_disable;
uniform vec2 cell = vec2(0.0);
uniform vec3 tint : source_color = vec3(1.0);
// Quanto si vede (0-1), e fin dove la fila si è già disegnata.
uniform float strength = 1.0;
uniform float drawn = 0.0;
// La luce che corre: dov'è, ogni quanto ce n'è una, quanto è lunga.
uniform float glow_at = 0.0;
uniform float glow_every = 30.0;
uniform float glow_long = 6.0;
varying vec3 wp;
varying float along;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float up = ground_at(wp.xz) + 0.07;
	VERTEX.y += up - wp.y;
	wp.y = up;
	along = INSTANCE_CUSTOM.x;
}

void fragment() {
	// Quattro disegni per riga: quante sono le righe lo dice il foglio.
	float rows = 4.0 * float(textureSize(sheet, 0).y) / float(textureSize(sheet, 0).x);
	vec4 d = texture(sheet, (cell + clamp(UV, 0.002, 0.998)) / vec2(4.0, rows));
	float here = along + (0.5 - UV.y) * 2.0;
	float behind = mod(glow_at - here, glow_every);
	float glow = smoothstep(glow_long, 0.0, behind) * smoothstep(0.0, 0.6, behind);
	vec3 c = d.r < 0.1 ? tint * 0.16 : (d.r < 0.8 ? tint * 0.8 : mix(tint, vec3(1.0), 0.35));
	// Di notte restano un po' più chiare del terreno, se no non si trovano.
	c *= mix(day_tint, vec3(1.0), 0.4);
	c = mix(c, mix(tint, vec3(1.0), 0.55) * 1.15, glow * 0.75 * step(0.1, d.r));
	ALBEDO = aired(c, length(VERTEX), wp.xz);
	ALPHA = d.a * strength * smoothstep(0.0, 1.5, drawn - here) * mix(0.86, 1.0, glow);
	if (ALPHA < 0.01) { discard; }
}
