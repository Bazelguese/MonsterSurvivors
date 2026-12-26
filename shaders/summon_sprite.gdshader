shader_type spatial;
// Le creature evocate (passo M25: Sproutlings, Shadow Brood), disegnate tutte
// insieme da un MultiMesh: lo sprite (tinto col colore dell'istanza) con un
// contorno del colore dell'elemento, come gli alleati, così non si confondono
// con l'orda. Il riquadro è più grande dello sprite di "margin" per lato, così
// il contorno ci sta. INSTANCE_CUSTOM: rgb = colore del contorno, a = quanto
// si accende (1 = niente; quando morde, di più).
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;

uniform sampler2D sprite : source_color, filter_linear, repeat_disable;
uniform float margin = 0.04;
// Spessore del contorno, in quota dello sprite.
uniform float width = 0.025;

const int TAPS = 12;

varying vec4 outline;
varying vec4 tint;

float alpha_at(vec2 uv) {
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return 0.0;
	}
	return texture(sprite, uv).a;
}

void vertex() {
	outline = INSTANCE_CUSTOM;
	tint = COLOR;
}

void fragment() {
	vec2 uv = (UV - margin) / (1.0 - 2.0 * margin);
	vec4 body = vec4(0.0);
	if (uv.x >= 0.0 && uv.y >= 0.0 && uv.x <= 1.0 && uv.y <= 1.0) {
		body = texture(sprite, uv);
	}
	if (body.a >= 0.5) {
		ALBEDO = body.rgb * tint.rgb * outline.a;
	} else {
		float near = 0.0;
		for (int k = 0; k < TAPS; k++) {
			float angle = 6.2831853 * float(k) / float(TAPS);
			near = max(near, alpha_at(uv + vec2(cos(angle), sin(angle)) * width));
		}
		if (near < 0.5) {
			discard;
		}
		ALBEDO = outline.rgb * outline.a;
	}
}
