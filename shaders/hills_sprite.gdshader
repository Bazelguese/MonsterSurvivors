shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// PROVA delle colline: uno sprite della squadra. È inclinato come la camera,
// ma per capire chi sta davanti conta come se fosse dritto in piedi: così una
// parete alle sue spalle non gli taglia la testa.
uniform sampler2D sprite : source_color, filter_linear_mipmap;
uniform bool flip = false;
uniform float strength = 1.0;

void vertex() {
	vec4 feet = MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	vec4 seen = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0);
	vec4 straight = PROJECTION_MATRIX * VIEW_MATRIX * (feet + vec4(0.0, VERTEX.y, 0.0, 0.0));
	seen.z = straight.z / straight.w * seen.w;
	POSITION = seen;
}

void fragment() {
	vec4 color = texture(sprite, vec2(flip ? 1.0 - UV.x : UV.x, UV.y));
	if (color.a < 0.5) {
		discard;
	}
	ALBEDO = color.rgb * strength;
}
