shader_type canvas_item;
// La schermata del duello tagliata via da una linea diagonale: quello che la linea
// ha già passato non c'è più, e lì vicino il bordo del taglio è acceso.

/// Fin dove è passata la linea (0 = non ancora, 1 = tutto lo schermo).
uniform float cut = 0.0;
/// Quanto pende (parte della larghezza) e quanto è largo il bordo acceso.
uniform float slope = 0.2;
uniform float edge = 0.02;
uniform vec4 glow : source_color = vec4(1.0, 0.95, 0.85, 1.0);

void fragment() {
	float at = (SCREEN_UV.x + (1.0 - SCREEN_UV.y) * slope) / (1.0 + slope) - cut * (1.0 + edge);
	if (at < -edge) {
		discard;
	}
	COLOR.rgb = mix(COLOR.rgb, glow.rgb, cut > 0.0 ? smoothstep(edge, 0.0, at) : 0.0);
	COLOR.a *= cut > 0.0 ? smoothstep(-edge, 0.0, at) : 1.0;
}
