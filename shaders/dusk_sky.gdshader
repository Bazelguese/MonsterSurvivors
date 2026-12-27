shader_type canvas_item;
// Il tramonto della prima schermata: il sole basso, le nuvole, la terra nera e le braci che
// salgono. A pixel grossi come il ramo dei cimeli. side_dark = quanto è buia la destra, dove
// nei passi dopo stanno le scritte.

uniform vec2 frame = vec2(1920.0, 1080.0);
uniform float grain = 3.0;
uniform vec2 sun = vec2(897.0, 330.0);
uniform float radius = 262.0;
uniform float ground = 712.0;
uniform float side_dark = 0.0;
uniform vec2 dark_from = vec2(900.0, 1160.0);
uniform vec3 deep : source_color = vec3(0.055, 0.016, 0.03);
uniform vec3 wine : source_color = vec3(0.23, 0.034, 0.055);
uniform vec3 blood : source_color = vec3(0.54, 0.082, 0.07);
uniform vec3 fire : source_color = vec3(0.87, 0.25, 0.105);
uniform vec3 gold : source_color = vec3(1.0, 0.6, 0.27);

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

vec3 tone(float light) {
	vec3 color = mix(deep, wine, smoothstep(0.0, 0.25, light));
	color = mix(color, blood, smoothstep(0.25, 0.5, light));
	color = mix(color, fire, smoothstep(0.5, 0.78, light));
	return mix(color, gold, smoothstep(0.78, 1.0, light));
}

void fragment() {
	vec2 cell = floor(UV * frame / grain);
	vec2 at = (cell + 0.5) * grain;
	float away = length(at - sun) / radius;
	// Il cielo: acceso attorno al sole e lungo l'orizzonte.
	float light = 0.2 + 0.4 * exp(-max(away - 1.0, 0.0) * 1.25);
	light += 0.13 * smoothstep(ground - 330.0, ground, at.y) * exp(-abs(at.x - sun.x) / 900.0);
	// Il sole, più rosso in basso dove entra nella foschia.
	float in_sun = (at.y - sun.y) / radius;
	light = mix(light, 0.97 - 0.2 * smoothstep(-0.2, 1.0, in_sun), smoothstep(1.006, 0.994, away));
	// Nuvole lunghe e scure, che passano piano; davanti al sole lo tagliano a strisce.
	float cloud = smoothstep(0.44, 0.68, cloudy(vec2(at.x / 620.0 - TIME * 0.011, at.y / 62.0)));
	cloud *= smoothstep(60.0, 330.0, at.y) * 0.62 + 0.3;
	light = mix(light, light * 0.5 + 0.04, cloud * 0.8);
	// Colline lontane, una fila sola.
	float hill = ground - 34.0 - 74.0 * cloudy(vec2(at.x / 330.0 + 3.7, 1.0)) * (0.55 + 0.45 * sin(at.x / 410.0));
	light = mix(light, 0.2, step(hill, at.y) * 0.85);
	// La terra: buia, con un filo di luce sul bordo.
	float edge = ground + 7.0 * (cloudy(vec2(at.x / 46.0, 9.0)) - 0.5) + 5.0 * dice(vec2(floor(at.x / 9.0), 4.0));
	float under = at.y - edge;
	if (under > 0.0) {
		float speckle = dice(cell * 0.37) * 0.05 * exp(-under / 90.0);
		light = 0.02 + 0.19 * exp(-under / 34.0) * exp(-abs(at.x - sun.x) / 700.0) + speckle;
	}
	// In alto e ai lati si spegne.
	light *= 1.0 - 0.45 * smoothstep(260.0, 0.0, at.y);
	light *= 1.0 - 0.35 * smoothstep(620.0, 1150.0, abs(at.x - sun.x));
	light *= 1.0 - side_dark * smoothstep(dark_from.x, dark_from.y, at.x);
	light = floor(light * 26.0 + mod(cell.x + cell.y, 2.0) * 0.5) / 26.0;
	vec3 color = tone(clamp(light, 0.0, 1.0));
	// Braci che salgono storte.
	for (int k = 0; k < 14; k++) {
		float seed = float(k) * 7.31;
		float pace = 16.0 + 30.0 * dice(vec2(seed, 1.0));
		float height = mod(dice(vec2(seed, 2.0)) * 900.0 + TIME * pace, 900.0);
		vec2 speck = vec2(dice(vec2(seed, 3.0)) * 1920.0 + 34.0 * sin(TIME * 0.5 + seed) + height * 0.16, 900.0 - height);
		vec2 gap = abs(at - speck);
		if (max(gap.x, gap.y) < 2.0 + 3.0 * dice(vec2(seed, 4.0))) {
			color = mix(color, gold, 0.75 * (1.0 - height / 900.0) * (1.0 - 0.8 * side_dark * smoothstep(dark_from.x, dark_from.y, at.x)));
		}
	}
	COLOR = vec4(color, COLOR.a);
}
