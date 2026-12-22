shader_type canvas_item;
// Il bordo chiaro attorno a uno sprite, come un adesivo ritagliato: per le
// creature grandi delle schermate di scelta (ChoicePoster). width è in pixel
// della texture.

uniform float width = 2.0;
uniform vec4 line_color : source_color = vec4(0.99, 0.98, 0.95, 1.0);

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 inside = texture(TEXTURE, UV);
	float around = 0.0;
	for (int k = 0; k < 16; k++) {
		float angle = float(k) * 0.3927;
		around = max(around, texture(TEXTURE, UV + vec2(cos(angle), sin(angle)) * width * TEXTURE_PIXEL_SIZE).a);
	}
	vec3 mixed = mix(line_color.rgb, inside.rgb, inside.a);
	COLOR = vec4(mixed, max(inside.a, around * line_color.a)) * tint;
}
