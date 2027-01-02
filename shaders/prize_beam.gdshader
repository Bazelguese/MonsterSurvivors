// La colonna di luce di un premio vista da vicino (PrizeLight): piena in mezzo, si perde ai lati e salendo; righe a
// pixel che vanno su.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(1.0);
uniform float strength = 1.0;
uniform float clock = 0.0;

void fragment() {
	float up = 1.0 - UV.y;
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float side = smoothstep(0.05, 0.95, facing);
	float cell = floor(UV.x * 44.0);
	float rise = fract(up * 2.2 - clock * (0.16 + 0.22 * fract(cell * 0.377)) + fract(cell * 0.618) * 3.0);
	float streak = step(0.9, rise) * step(0.5, fract(cell * 0.71));
	float band = floor(up * 60.0) / 60.0;
	float foot = smoothstep(0.07, 0.0, band) * 0.8;
	ALBEDO = tint * strength * (side * 0.42 * (1.0 - band) + streak * 0.5 * side * (1.0 - band) + foot * side);
}
