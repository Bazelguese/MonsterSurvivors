// Il fumo che un élite battuto sputa a ogni battito: nuvole viola scuro, più chiare in alto a sinistra, che
// schizzano via dal corpo, rallentano, salgono e si consumano. Ogni copia sa da sé quando parte.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float clock = 0.0;
uniform vec3 color : source_color;
uniform vec3 light : source_color;
uniform vec3 edge : source_color;

varying flat vec4 mine;
varying flat float age;

void vertex() {
	// x = quando parte, y = da che parte, z e w = a caso. Quanto è grande il corpo lo dice la copia (la sua scala).
	mine = INSTANCE_CUSTOM;
	age = (clock - mine.x) / (0.4 + 0.5 * mine.z);
	float shown = step(0.0, age) * step(age, 1.0);
	float grown = 1.0 - exp(-age * 5.0);
	// Allungato nel verso in cui parte, poi si fa tondo; chi va lontano è più piccolo.
	vec2 size = (0.42 - 0.24 * mine.w) * mix(vec2(0.7, 0.3), vec2(1.15, 1.0), grown) * shown;
	vec2 way = vec2(cos(mine.y), sin(mine.y) * 0.75);
	vec2 along = normalize(way);
	vec2 shape = along * VERTEX.x * size.x + vec2(-along.y, along.x) * VERTEX.y * size.y;
	float out_ = (0.08 + 0.95 * mine.w * mine.w) * grown;
	VERTEX = vec3(shape + way * out_ + vec2(sin(age * 4.0 + mine.z * 6.28) * 0.04 * age, age * age * 0.34), VERTEX.z);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

const float DOTS[16] = { 0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0 };

void fragment() {
	vec2 at = UV - 0.5;
	vec2 seed = mine.zw * 50.0;
	vec2 curl = vec2(noise(UV * 3.0 + seed + age), noise(UV * 3.0 - seed - age)) - 0.5;
	float puffs = noise(UV * 4.5 + seed + curl * 2.2 + vec2(0.0, age * 1.4)) * 0.6 + noise(UV * 10.0 - seed + curl * 3.0) * 0.4;
	float left = 0.46 - length(at) + (puffs - 0.55) * 0.55 - age * age * 0.45;
	// I bordi si sfilacciano a puntini, come la polvere degli altri effetti.
	ivec2 dot_ = ivec2(FRAGCOORD.xy / 3.0) % 4;
	if (left < 0.13 * (DOTS[dot_.y * 4 + dot_.x] + 0.5) / 16.0) {
		discard;
	}
	float lit = smoothstep(0.35, 0.75, puffs + (at.x + at.y) * -0.35);
	ALBEDO = mix(mix(color, light, lit * 0.8), edge, smoothstep(0.72, 0.8, puffs) * (1.0 - age));
}
