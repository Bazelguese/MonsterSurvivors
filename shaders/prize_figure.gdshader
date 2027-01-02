// Chi si vede dentro la luce di un premio (PrizeLight): il suo disegno si riconosce, nei soli toni della luce.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_always, fog_disabled;
uniform sampler2D sprite : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float clock = 0.0;
// Compare dai piedi in su.
uniform float shown = 1.0;

void fragment() {
	vec4 texel = texture(sprite, UV);
	float veil = fract(sin(dot(floor(UV2 * 90.0), vec2(12.9, 78.2))) * 43758.5);
	if (texel.a < 0.5 || (1.0 - UV2.y) + veil * 0.16 > shown * 1.3) { discard; }
	float light = dot(texel.rgb, vec3(0.35, 0.5, 0.15));
	float tone = floor(smoothstep(0.02, 0.8, light) * 5.0 + 0.5) / 5.0;
	vec3 middle = tint * 0.82;
	vec3 color = tone < 0.5 ? mix(tint * 0.34, middle, tone * 2.0) : mix(middle, mix(tint, vec3(1.0), 0.62) * 0.98, tone * 2.0 - 1.0);
	color += tint * 0.22 * step(0.93, fract(clock * 0.28 - (1.0 - UV2.y) * 0.9));
	ALBEDO = color * (0.94 + 0.06 * step(0.5, fract(floor(UV2.y * 90.0) * 0.5)));
	ALPHA = 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
