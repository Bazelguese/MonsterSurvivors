// La colonna di luce di un premio acceso (prova sulla brughiera): piena in basso,
// sfuma salendo, con righe che vanno su. L'orologio è quello del gioco.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(1.0);
uniform float strength = 1.0;
uniform float clock = 0.0;

void fragment() {
	float up = 1.0 - UV.y;
	float bands = 0.6 + 0.4 * step(0.5, fract(up * 5.0 - clock * 0.7 + floor(UV.x * 12.0) * 0.37));
	ALBEDO = tint * strength * (1.0 - up) * (1.0 - up) * bands * 1.2;
}
