// Le lingue del falò (CampFire): un foglio del forno degli effetti, coi colori del fuoco vero e i
// pixel ben in vista. Ogni lingua ha il suo materiale: parte da un punto diverso del giro.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D sheet : filter_nearest, repeat_disable;
uniform float columns = 1.0;
// Da che fotogramma comincia il giro che si ripete, e quanti sono.
uniform vec2 loop = vec2(0.0, 1.0);
uniform vec3 warm[8] : source_color;
uniform float clock = 0.0;
uniform float start = 0.0;
uniform bool flip = false;

void fragment() {
	float frame = loop.x + mod(floor(clock + start * loop.y), loop.y);
	vec2 inside = clamp(vec2(flip ? 1.0 - UV.x : UV.x, UV.y), vec2(0.001), vec2(0.999));
	vec3 data = texture(sheet, vec2((frame + inside.x) / columns, inside.y)).rgb;
	if (data.b < 0.5) {
		discard;
	}
	ALBEDO = warm[(int(data.r * 255.0 + 0.5) & 127) / 16];
}
