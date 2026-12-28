shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tone : source_color = vec4(1.0);
uniform int shape = 0; // 0 = sbuffo tondo, 1 = lama di luce
void fragment() {
	float a = 0.0;
	if (shape == 0) a = smoothstep(0.5, 0.05, length(UV - 0.5));
	else a = smoothstep(0.0, 0.35, UV.x) * smoothstep(1.0, 0.65, UV.x) * smoothstep(1.0, 0.1, UV.y);
	ALBEDO = tone.rgb; ALPHA = a * tone.a;
}
