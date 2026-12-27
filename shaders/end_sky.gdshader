shader_type canvas_item;
// Il cielo e la terra della fine della partita, a pixel grossi: di notte buio con le stelle, all'alba col
// sole che sale dall'orizzonte dove arriva il sentiero. A destra, dove stanno le scritte, è scuro.

uniform vec2 frame = vec2(1920.0, 1080.0);
uniform float grain = 3.0;
uniform float dawn = 0.0;
// Quanto è salito il sole (0-1).
uniform float rise = 1.0;
uniform vec2 sun = vec2(590.0, 418.0);
uniform vec2 dark_from = vec2(1090.0, 1260.0);
uniform vec3 night_high : source_color = vec3(0.028, 0.05, 0.078);
uniform vec3 night_low : source_color = vec3(0.13, 0.25, 0.28);
uniform vec3 day_high : source_color = vec3(0.1, 0.11, 0.205);
uniform vec3 plum : source_color = vec3(0.34, 0.21, 0.36);
uniform vec3 rose : source_color = vec3(0.66, 0.35, 0.36);
uniform vec3 orange : source_color = vec3(0.94, 0.62, 0.33);
uniform vec3 cream : source_color = vec3(1.0, 0.89, 0.66);
uniform vec3 night_side : source_color = vec3(0.02, 0.031, 0.05);
uniform vec3 day_side : source_color = vec3(0.09, 0.088, 0.15);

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

vec3 day(float light) {
	vec3 color = mix(day_high, plum, smoothstep(0.0, 0.3, light));
	color = mix(color, rose, smoothstep(0.28, 0.55, light));
	color = mix(color, orange, smoothstep(0.5, 0.8, light));
	return mix(color, cream, smoothstep(0.78, 1.0, light));
}

void fragment() {
	vec2 cell = floor(UV * frame / grain);
	vec2 at = (cell + 0.5) * grain;
	float dots = mod(cell.x + cell.y, 2.0) * 0.5;
	float horizon = sun.y;
	float hill = horizon - 5.0 - 32.0 * cloudy(vec2(at.x / 250.0 + 3.7, 1.0)) * (0.5 + 0.5 * sin(at.x / 330.0));
	float cloud = smoothstep(0.46, 0.7, cloudy(vec2(at.x / 560.0 - TIME * 0.008, at.y / 54.0)));
	vec2 away = (at - vec2(sun.x, horizon)) / vec2(1.0, 0.72);
	float near = exp(-length(away) / mix(190.0, 420.0, rise));
	vec3 night_sky = mix(night_high, night_low, floor((near * 0.95 + 0.12 * cloud * near) * 22.0 + dots) / 22.0);
	// Le stelle: poche, e respirano.
	float star = step(0.9984, dice(cell * 1.31 + 7.0)) * smoothstep(horizon - 40.0, 60.0, at.y);
	night_sky += star * (0.32 + 0.26 * sin(TIME * 1.3 + cell.x)) * (1.0 - cloud);
	// L'alba: la luce si allarga dal sole, con le nuvole basse accese da sotto.
	float light = clamp(near * mix(0.7, 1.18, rise) + 0.05, 0.0, 1.0);
	light = mix(light, light * 0.7 + 0.03, cloud * 0.6 * smoothstep(40.0, 260.0, at.y));
	vec2 disc = vec2(sun.x, horizon + mix(66.0, -14.0, rise));
	light = mix(light, 1.0, smoothstep(58.0, 55.0, length(at - disc)));
	vec3 day_sky = day(floor(light * 24.0 + dots) / 24.0);
	vec3 color = mix(night_sky, day_sky, dawn);
	color = mix(color, mix(night_high * 0.75, mix(day_high, plum, 0.35 + 0.65 * near), dawn), step(hill, at.y));
	// La terra: più chiara verso l'orizzonte, coi ciuffi appena accennati.
	if (at.y > horizon) {
		float under = (at.y - horizon) / (frame.y - horizon);
		float speckle = (dice(cell * 0.37) - 0.5) * 0.022 * (1.0 - 0.6 * under);
		vec3 far = mix(vec3(0.066, 0.108, 0.122), vec3(0.3, 0.2, 0.2) + 0.32 * vec3(1.0, 0.55, 0.3) * exp(-abs(at.x - sun.x) / 230.0) * exp(-under * 9.0) * rise, dawn);
		vec3 close = mix(vec3(0.018, 0.03, 0.044), vec3(0.055, 0.05, 0.085), dawn);
		color = mix(far, close, pow(floor(under * 40.0 + dots) / 40.0, 0.55)) + speckle;
	}
	color = mix(color, mix(night_side, day_side, dawn), smoothstep(dark_from.x, dark_from.y, at.x) * 0.94);
	COLOR = vec4(color, COLOR.a);
}
