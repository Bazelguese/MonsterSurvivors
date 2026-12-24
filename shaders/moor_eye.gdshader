// L'occhio della pietra (prova sulla brughiera, D8): palpebre di sasso, iride che segue
// chi guarda (look: a destra, verso la camera). Cambia padrone e colore; col fulmine si brucia.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
#include "res://shaders/moor.gdshaderinc"
uniform vec3 tint : source_color;
uniform vec3 after_tint : source_color;
uniform vec2 look = vec2(0.0);
uniform float turned = 0.0;
uniform float burnt = 0.0;
uniform float left = 1.0;
varying vec3 wp;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = (floor(UV * vec2(56.0, 36.0)) + 0.5) / vec2(56.0, 36.0) * 2.0 - 1.0;
	// Ogni tanto batte le palpebre; mentre cambia si chiude e si riapre.
	float beat = fract(clock * 0.23);
	float open = 1.0 - smoothstep(0.03, 0.0, abs(beat - 0.5)) * 0.95;
	open *= mix(1.0 - 0.95 * sin(turned * 3.1416), 1.0 - 0.8 * turned, burnt);
	float bow = 1.0 - p.x * p.x;
	float lid = abs(p.y) - bow * 0.72 * open;
	vec3 ink = vec3(0.07, 0.04, 0.07);
	vec3 own = mix(tint, after_tint, smoothstep(0.45, 0.55, turned));
	vec2 at = (p - vec2(look.x * 0.34, look.y * 0.16)) * vec2(1.55, 1.0);
	float far = length(at);
	vec3 c = mix(own * 0.42, own * 0.26, smoothstep(0.4, 0.8, abs(p.x)));
	c = mix(c, own * 1.05, step(far, 0.56));
	c = mix(c, mix(own, vec3(1.0, 0.95, 0.85), 0.62), step(far, 0.4) * step(0.5, vnoise(vec2(atan(at.y, at.x) * 5.0, 2.0)) + 0.18));
	c = mix(c, ink, step(length(at * vec2(2.7, 1.0)), 0.4));
	c = mix(c, vec3(1.0), step(length(at - vec2(-0.2, -0.24)), 0.1));
	// Bruciato: la fessura che resta sfrigola.
	float spark = step(0.55, vnoise(vec2(p.x * 7.0, floor(clock * 16.0) * 3.0)));
	c = mix(c, mix(after_tint, vec3(1.0), 0.5) * (0.5 + 0.6 * spark), burnt * step(0.5, turned));
	c = mix(ink, c, step(lid, -0.05));
	ALBEDO = aired(c, length(VERTEX), wp.xz);
	ALPHA = step(lid, 0.12) * step(abs(p.x), 0.97) * step(0.02, left);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
