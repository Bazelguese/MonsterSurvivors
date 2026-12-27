shader_type canvas_item;
// Il buio delle domande dell'inizio: quasi nero, con un'aria che si muove piano dietro le scritte.

uniform vec3 dark : source_color = vec3(0.012, 0.011, 0.018);
uniform vec3 haze : source_color = vec3(0.085, 0.08, 0.115);
// Dove sta la luce (0-1) e quanto è forte.
uniform vec2 at = vec2(0.5, 0.42);
uniform float strength = 1.0;
uniform float clock = 0.0;

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i), dice(i + vec2(1.0, 0.0)), f.x), mix(dice(i + vec2(0.0, 1.0)), dice(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - at) * vec2(1.78, 1.0);
	float near = smoothstep(0.85, 0.0, length(p * vec2(0.75, 1.15)));
	float air = cloud(UV * vec2(5.0, 3.0) + vec2(clock * 0.05, -clock * 0.03)) * 0.6 + cloud(UV * vec2(11.0, 7.0) - vec2(clock * 0.07, clock * 0.02)) * 0.4;
	vec3 color = mix(dark, haze, near * near * (0.35 + 0.65 * air) * strength);
	// Un filo di grana, se no il buio fa le strisce.
	COLOR = vec4(color + (dice(FRAGCOORD.xy) - 0.5) * 0.006, 1.0);
}
