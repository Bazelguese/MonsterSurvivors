shader_type canvas_item;
// La notte dietro al ramo dei cimeli: la luna, il suo alone, nuvole che passano e qualche
// bruscolo portato dal vento. A pixel grossi come il ramo; a destra si fa buio per le scritte.
// L'orologio è quello vero, perché il gioco sotto è fermo.

uniform vec2 frame = vec2(1920.0, 1080.0);
uniform float grain = 3.0;
uniform vec2 moon = vec2(690.0, 600.0);
uniform float radius = 575.0;
uniform vec3 deep : source_color = vec3(0.022, 0.034, 0.055);
uniform vec3 night : source_color = vec3(0.063, 0.094, 0.129);
uniform vec3 haze : source_color = vec3(0.18, 0.243, 0.282);
uniform vec3 stain : source_color = vec3(0.588, 0.651, 0.643);
uniform vec3 bone : source_color = vec3(0.886, 0.894, 0.831);
uniform vec2 dark_from = vec2(1180.0, 1420.0);

float dice(vec2 at) {
	at = fract(at * vec2(0.1031, 0.1137));
	at += dot(at, at.yx + 33.33);
	return fract((at.x + at.y) * at.x * 17.0);
}

float cloudy(vec2 at) {
	float sum = 0.0;
	float share = 0.5;
	for (int k = 0; k < 4; k++) {
		vec2 cell = floor(at);
		vec2 in_cell = fract(at);
		in_cell = in_cell * in_cell * (3.0 - 2.0 * in_cell);
		sum += share * mix(mix(dice(cell), dice(cell + vec2(1.0, 0.0)), in_cell.x), mix(dice(cell + vec2(0.0, 1.0)), dice(cell + vec2(1.0, 1.0)), in_cell.x), in_cell.y);
		at = at * 2.03 + 17.3;
		share *= 0.5;
	}
	return sum;
}

// La scala dei toni, dal buio all'osso.
vec3 tone(float light) {
	vec3 color = mix(deep, night, smoothstep(0.0, 0.3, light));
	color = mix(color, haze, smoothstep(0.3, 0.55, light));
	color = mix(color, stain, smoothstep(0.55, 0.8, light));
	return mix(color, bone, smoothstep(0.8, 1.0, light));
}

void fragment() {
	vec2 cell = floor(UV * frame / grain);
	vec2 at = (cell + 0.5) * grain;
	float away = length(at - moon) / radius;
	// Il cielo: chiaro attorno alla luna.
	float light = 0.12 + 0.5 * exp(-max(away - 1.0, 0.0) * 2.6);
	// La luna, con le sue macchie: grandi e morbide, più qualche cratere.
	float on_moon = smoothstep(1.004, 0.996, away);
	float stains = smoothstep(0.47, 0.6, cloudy(at / 520.0 + 5.2)) * 0.22;
	light = mix(light, 1.0 - stains - 0.13 * smoothstep(0.7, 1.0, away), on_moon);
	// Nuvole basse e lunghe, che passano piano.
	float cloud = smoothstep(0.46, 0.7, cloudy(vec2(at.x / 760.0 - TIME * 0.014, at.y / 95.0)));
	cloud *= smoothstep(560.0, 860.0, at.y);
	light = mix(light, 0.42 + 0.12 * on_moon, cloud * 0.75);
	// Il fondo e la destra restano bui.
	light *= 1.0 - 0.9 * smoothstep(840.0, 1080.0, at.y);
	light *= 1.0 - 0.86 * smoothstep(dark_from.x, dark_from.y, at.x);
	// Pochi toni, sfumati a scacchi.
	light = floor(light * 26.0 + mod(cell.x + cell.y, 2.0) * 0.5) / 26.0;
	vec3 color = tone(clamp(light, 0.0, 1.0));
	// Bruscoli nel vento.
	for (int k = 0; k < 9; k++) {
		float seed = float(k) * 7.31;
		float pace = 18.0 + 26.0 * dice(vec2(seed, 1.0));
		vec2 speck = vec2(mod(dice(vec2(seed, 2.0)) * 2100.0 + TIME * pace, 2100.0) - 90.0, dice(vec2(seed, 3.0)) * 1000.0 + 26.0 * sin(TIME * 0.6 + seed));
		vec2 gap = abs(at - speck);
		float half_size = 2.0 + 4.0 * dice(vec2(seed, 4.0));
		if (max(gap.x, gap.y) < half_size) {
			color = mix(color, bone, 0.3 * (1.0 - 0.7 * smoothstep(dark_from.x, dark_from.y, at.x)));
		}
	}
	COLOR = vec4(color, COLOR.a);
}
