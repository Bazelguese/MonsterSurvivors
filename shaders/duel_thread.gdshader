// Il filo di luce a terra dal domatore a chi ha la parola: una riga sottile con dei
// lampi che corrono verso il mostro. Si accende quando si conferma.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(1.0);
uniform float amount = 0.0;

void fragment() {
	float along = floor(UV.x * 120.0) / 120.0;
	float across = abs(UV.y * 2.0 - 1.0);
	float core = smoothstep(0.34, 0.12, across);
	float halo = smoothstep(1.0, 0.0, across) * 0.35;
	float run = pow(0.5 + 0.5 * sin(along * 18.0 - TIME * (4.0 + 8.0 * step(0.6, amount))), 3.0);
	float ends = smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.94, UV.x);
	ALBEDO = mix(color, vec3(1.0), core * run * 0.6 * amount);
	ALPHA = clamp(core * (0.55 + 0.6 * run) + halo, 0.0, 1.0) * ends * amount;
}
