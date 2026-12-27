// Il contorno luminoso di un mostro a ossa (nel Focus, in sella, quando lancia). Il corpo si
// ridisegna tutto di un colore, spostato di poco in otto direzioni e appena dietro: quello che
// sporge è il contorno, e segue la posa. Le copie si coprono fra loro, ma ogni punto si colora
// una volta sola (lo segna lo stencil).
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
stencil_mode read, write, compare_not_equal, 4;

uniform sampler2D sprite : filter_linear_mipmap, repeat_disable;
uniform vec4 glow_color : source_color = vec4(1.0);
uniform float strength = 0.0;

void vertex() {
	// Tutti i pezzi sullo stesso piano, dietro al corpo.
	VERTEX.z = 0.0;
}

void fragment() {
	if (texture(sprite, UV).a < 0.5) {
		discard;
	}
	ALBEDO = glow_color.rgb;
	ALPHA = glow_color.a * strength;
}
