shader_type canvas_item;
render_mode unshaded;
// Una creatura ancora corrotta nella schermata del patto (smalto, passo S5): la sua sagoma in viola a toni
// netti, col bordo lilla. Gli occhi rossi li disegna PactBoard.

uniform vec4 low : source_color;
uniform vec4 mid : source_color;
uniform vec4 high : source_color;
uniform vec4 edge : source_color;
// Quanto è spesso il bordo, in punti del disegno.
uniform float thick = 2.0;

void fragment() {
	vec4 here = texture(TEXTURE, UV);
	float light = dot(here.rgb, vec3(0.299, 0.587, 0.114));
	vec3 tone = light > 0.62 ? high.rgb : light > 0.26 ? mid.rgb : low.rgb;
	vec2 step_uv = TEXTURE_PIXEL_SIZE * thick;
	float around = min(min(texture(TEXTURE, UV + vec2(step_uv.x, 0.0)).a, texture(TEXTURE, UV - vec2(step_uv.x, 0.0)).a),
			min(texture(TEXTURE, UV + vec2(0.0, step_uv.y)).a, texture(TEXTURE, UV - vec2(0.0, step_uv.y)).a));
	COLOR = vec4(around < 0.5 ? edge.rgb : tone, step(0.5, here.a) * COLOR.a);
}
