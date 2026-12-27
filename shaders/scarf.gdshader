shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// La stoffa dei menu: una striscia della sciarpa del domatore, a toni netti e coi quadretti
// del suo tessuto, l'orlo sfilacciato e la scritta sopra. La forma e le pieghe le fa ScarfStrip.

uniform vec3 deep : source_color = vec3(0.27, 0.115, 0.03);
uniform vec3 shade : source_color = vec3(0.50, 0.235, 0.05);
uniform vec3 cloth : source_color = vec3(0.78, 0.40, 0.065);
uniform vec3 bright : source_color = vec3(0.93, 0.55, 0.12);
uniform vec3 raw_dark : source_color = vec3(0.10, 0.075, 0.10);
uniform vec3 raw_light : source_color = vec3(0.24, 0.19, 0.22);
uniform vec3 band : source_color = vec3(0.16, 0.06, 0.05);
// La scritta: chiara, o scura sulla stoffa accesa.
uniform vec3 bone : source_color = vec3(0.93, 0.80, 0.62);
uniform vec3 ink : source_color = vec3(0.07, 0.035, 0.04);

uniform sampler2D name_mask : filter_linear, repeat_disable;
uniform sampler2D value_mask : filter_linear, repeat_disable;
// Quanto è larga ogni scritta rispetto all'altezza (0 = non c'è).
uniform float name_aspect = 0.0;
uniform float value_aspect = 0.0;
// Dove comincia il nome e quanto prima della fine finisce il valore, in unità.
uniform float name_at = 0.2;
uniform float value_end = 0.2;
// Quanto è alta la riga della scritta, in unità.
uniform float letter = 0.2;

uniform float seed = 0.0;
// Lunga e larga quanto, in unità.
uniform float len = 2.0;
uniform float wide = 0.3;
// Quanto è accesa: 0 = le altre, 1 = quella scelta.
uniform float chosen = 0.0;
uniform float lit = 0.5;
// Quanta è tinta (0-1); il resto è stoffa grezza.
uniform float dyed = 1.0;

const float WEAVE = 110.0;

varying vec3 facing;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i), dice(i + vec2(1.0, 0.0)), f.x), mix(dice(i + vec2(0.0, 1.0)), dice(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	facing = NORMAL;
}

void fragment() {
	vec2 spot = UV * vec2(len, wide);
	vec2 px = floor(spot * WEAVE) / WEAVE;
	float edge = min(UV.y, 1.0 - UV.y) * wide;
	if (edge < 0.012 * cloud(vec2(px.x * 22.0, step(0.5, UV.y) * 9.0))) {
		discard;
	}
	float left = len - spot.x;
	float thread = dice(vec2(floor(UV.y * wide * 85.0), 3.0));
	if (left < 0.03 + 0.125 * thread * thread) {
		discard;
	}
	float light = dot(normalize(facing), normalize(vec3(-0.35, 0.75, 0.6))) * 0.75;
	light += (cloud(px * 9.0) - 0.5) * 0.35 + (cloud(px * 34.0) - 0.5) * 0.18;
	light += (mod(floor(spot.x * WEAVE) + floor(spot.y * WEAVE), 2.0) - 0.5) * 0.16;
	vec3 color = light < 0.18 ? deep : light < 0.40 ? shade : light < 0.68 ? cloth : bright;
	float bands = step(0.15, left) * step(left, 0.175) + step(0.105, left) * step(left, 0.12);
	color = mix(color, band, bands * 0.8);
	float tinted = step(UV.x + (cloud(px * 40.0) - 0.5) * 0.012, dyed);
	color = mix(mix(raw_dark, raw_light, smoothstep(0.1, 0.9, light)), color, tinted);
	color *= lit;
	float written = 0.0;
	float row = 0.5 + (UV.y - 0.5) * wide / letter;
	bool in_row = row > 0.0 && row < 1.0;
	if (name_aspect > 0.0 && in_row) {
		float at = (spot.x - name_at) / (letter * name_aspect);
		written = at > 0.0 && at < 1.0 ? texture(name_mask, vec2(at, row)).a : 0.0;
	}
	// Mentre la stoffa si srotola il valore aspetta che il nome sia tutto fuori.
	float value_room = len - value_end - letter * value_aspect - name_at - letter * name_aspect;
	if (value_aspect > 0.0 && in_row && value_room > 0.0) {
		float at = 1.0 - (left - value_end) / (letter * value_aspect);
		written = max(written, at > 0.0 && at < 1.0 ? texture(value_mask, vec2(at, row)).a : 0.0);
	}
	color = mix(color, mix(bone, ink, chosen * tinted), written * (0.93 + 0.07 * cloud(px * 60.0)));
	ALBEDO = color;
}
