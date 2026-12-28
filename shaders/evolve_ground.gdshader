// La luce dell'evoluzione sul terreno: una pozza morbida e il cerchio che si allarga quando si apre.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec3 color : source_color;
uniform float strength = 0.0;
// Fin dove è arrivato il cerchio (0-1) e quanto è acceso.
uniform float ring = 0.0;
uniform float ring_power = 0.0;

void fragment() {
	float far = length(UV * 2.0 - 1.0);
	float glow = pow(clamp(1.0 - far, 0.0, 1.0), 1.7);
	float wave = smoothstep(0.3, 0.0, ring - far) * step(far, ring) * 0.35 + smoothstep(0.025, 0.0, abs(far - ring)) * 0.7;
	ALBEDO = color * (glow * strength + wave * ring_power * smoothstep(1.0, 0.8, far));
}
