shader_type canvas_item;
// Le sciarpe appese nelle domande dell'inizio: in alto si perdono nel buio.

uniform float from = 0.27;
uniform float to = 0.5;

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	COLOR = vec4(own.rgb, own.a * smoothstep(from, to, UV.y)) * COLOR;
}
