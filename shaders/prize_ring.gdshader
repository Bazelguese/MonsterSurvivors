// Il posto in più (PrizeLight): un cerchio di luce a terra, a tratti che girano piano.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(1.0);
uniform float strength = 1.0;
uniform float clock = 0.0;

void fragment() {
	vec2 at = (floor(UV * 72.0) + 0.5) / 72.0 - 0.5;
	float far = length(at) * 2.0;
	float turn = atan(at.y, at.x) / TAU + clock * 0.05;
	float line = step(0.8, far) * step(far, 0.93) * step(0.22, fract(turn * 10.0));
	float fill = step(far, 0.8) * 0.16 * (0.5 + 0.5 * far);
	ALBEDO = tint * strength * (line * 0.95 + fill);
}
