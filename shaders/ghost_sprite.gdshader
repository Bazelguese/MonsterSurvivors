shader_type spatial;
// Il fantasma di Fantasmango, nell'orda e nel duello: la sagoma chiara di un mostro. Si riconosce dai
// segni del suo disegno, che restano appena più scuri, e il bordo è più acceso del dentro.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D picture : source_color, filter_nearest, repeat_disable;
uniform vec4 tint : source_color = vec4(0.8, 0.93, 1.0, 0.55);
// Quanto del disegno si legge dentro la sagoma, e quanto è più acceso il bordo.
uniform float detail = 0.45;
uniform float rim = 0.45;
// Spessore del bordo, in quota dello sprite.
uniform float width = 0.012;

void fragment() {
	vec4 body = texture(picture, UV);
	if (body.a < 0.5) {
		discard;
	}
	float edge = 1.0 - min(min(texture(picture, UV + vec2(width, 0.0)).a, texture(picture, UV - vec2(width, 0.0)).a), min(texture(picture, UV + vec2(0.0, width)).a, texture(picture, UV - vec2(0.0, width)).a));
	float light = dot(body.rgb, vec3(0.3, 0.55, 0.15));
	ALBEDO = tint.rgb * mix(1.0 - detail, 1.0, max(smoothstep(0.0, 0.6, light), edge));
	ALPHA = tint.a * mix(1.0, 1.0 + rim, edge);
}
