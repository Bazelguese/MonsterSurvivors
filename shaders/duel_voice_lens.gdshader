// L'aria che trema dove passa la voce del boss (DuelVoice): un quadro rivolto alla camera che ridisegna
// quello che ha dietro spostato a onde, dal centro in fuori. Ai bordi non sposta niente.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float force = 0.0;
// Di quanto sposta, in altezze dello schermo.
uniform float bends = 0.016;
uniform float beat = 0.0;

void fragment() {
	vec2 from = UV * 2.0 - 1.0;
	float far = length(from);
	float here = smoothstep(1.0, 0.55, far) * force;
	float ripple = sin(far * 17.0 - beat * 40.0);
	vec2 way = far > 0.001 ? from / far : vec2(0.0);
	way.x *= VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
	ALBEDO = texture(screen, SCREEN_UV + way * ripple * bends * here).rgb;
	ALPHA = smoothstep(0.0, 0.15, here);
}
