shader_type spatial;
// Il contorno luminoso di uno sprite: la sua sagoma allargata, di un colore
// pieno, disegnata appena dietro di lui. Il riquadro è più grande dello sprite
// di "margin" (quota) per lato, così il contorno ci sta.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D sprite : filter_linear, repeat_disable;
uniform bool flip = false;
uniform float margin = 0.05;
// Spessore del contorno, in quota della larghezza e dell'altezza dello sprite.
uniform vec2 width = vec2(0.03);
uniform vec4 glow_color : source_color = vec4(1.0);
uniform float strength = 0.0;

const int TAPS = 16;

float alpha_at(vec2 uv) {
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return 0.0;
	}
	return texture(sprite, uv).a;
}

void fragment() {
	vec2 uv = (UV - margin) / (1.0 - 2.0 * margin);
	if (flip) {
		uv.x = 1.0 - uv.x;
	}
	// Quanto è vicino alla sagoma: il massimo su due anelli attorno al punto.
	float near = alpha_at(uv);
	for (int k = 0; k < TAPS; k++) {
		float angle = 6.2831853 * float(k) / float(TAPS);
		vec2 dir = vec2(cos(angle), sin(angle)) * width;
		near = max(near, alpha_at(uv + dir));
		near = max(near, alpha_at(uv + dir * 0.5) * 0.9);
	}
	ALBEDO = glow_color.rgb;
	ALPHA = clamp(near, 0.0, 1.0) * glow_color.a * strength;
}
