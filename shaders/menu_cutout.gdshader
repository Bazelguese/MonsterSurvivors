shader_type canvas_item;
// Le figure di un menu ritagliate sopra la partita, con la loro ombra netta di lato.

uniform vec2 drop = vec2(0.0073, 0.0167);
uniform float drop_strength = 0.45;
uniform float shown = 1.0;

void fragment() {
	vec4 figure = texture(TEXTURE, UV);
	float under = texture(TEXTURE, UV - drop).a * drop_strength;
	float cover = figure.a + under * (1.0 - figure.a);
	vec3 color = figure.rgb * figure.a / max(cover, 0.0001);
	COLOR = vec4(color, cover * shown);
}
