// La luce dell'involucro sul terreno: una macchia tonda che si somma, mossa dal fuoco.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec3 color : source_color;
uniform float strength = 0.0;

void fragment() {
	float far = length(UV * 2.0 - 1.0);
	float glow = pow(clamp(1.0 - far, 0.0, 1.0), 1.7);
	ALBEDO = color * glow * strength;
}
