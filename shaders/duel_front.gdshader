// Il cerchio di luce di chi ha la parola: un anello con otto tacche che girano piano e
// un alone dentro. Steso a terra, a quadretti come il resto.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(1.0);
uniform float amount = 0.0;

const float SQUARES = 84.0;
// Il disegno è una volta e mezza il cerchio (DuelFront.GLOW_ROOM).
const float GLOW_ROOM = 1.5;

void fragment() {
	vec2 p = ((floor(UV * SQUARES) + 0.5) / SQUARES * 2.0 - 1.0) * GLOW_ROOM;
	float far = length(p);
	float angle = atan(p.y, p.x) + TIME * 0.5;
	float ring = smoothstep(0.10, 0.02, abs(far - 0.96));
	float notches = smoothstep(0.55, 0.75, cos(angle * 8.0)) * smoothstep(0.09, 0.03, abs(far - 0.76));
	float inside = smoothstep(1.0, 0.1, far) * 0.32;
	float halo = smoothstep(GLOW_ROOM, 0.96, far) * step(0.96, far) * 0.35;
	float beat = 0.86 + 0.14 * sin(TIME * 2.6);
	float light = (ring + notches * 0.9 + inside + halo) * beat;
	ALBEDO = mix(color, vec3(1.0), clamp(ring - 0.75, 0.0, 0.25));
	ALPHA = clamp(light, 0.0, 1.0) * amount;
}
