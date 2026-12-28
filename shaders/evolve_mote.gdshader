// Faville che salgono e scaglie di cenere che saltano via: ogni copia sa da sé dove sta, dal suo numero e
// dall'orologio della scena. Così non c'è niente da portare avanti, e saltando la scena non resta niente.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float clock = 0.0;
// Faville: quante sono accese (0-1), quanto salgono, quanto è larga la base.
uniform float amount = 0.0;
uniform float rise = 2.0;
// Scaglie: da quanti secondi è scoppiato (sotto zero = non sono faville che salgono).
uniform float burst = -1.0;
uniform float push = 1.5;
uniform float fall = 2.5;
uniform float life = 1.2;
uniform vec3 hot : source_color;
uniform vec3 cool : source_color;

varying flat vec4 mine;
varying flat float left;

void vertex() {
	mine = INSTANCE_CUSTOM;
	vec3 move = vec3(0.0);
	float size = 0.0;
	if (burst >= 0.0) {
		float t = burst;
		left = 1.0 - clamp(t / (life * (0.5 + 0.5 * mine.z)), 0.0, 1.0);
		vec2 way = vec2(mine.x * 2.0 - 1.0, 0.25 + mine.y);
		float eased = 1.0 - exp(-t * 2.6);
		move = vec3(way * push * eased, 0.35 * (mine.w - 0.4) * eased);
		move.y -= fall * t * t * 0.35 * mine.z;
		size = smoothstep(0.0, 0.05, t) * sqrt(left);
	} else {
		float age = fract(clock * (0.45 + 0.5 * mine.y) + mine.x);
		left = 1.0 - age;
		move = vec3(sin(age * 7.0 + mine.z * 20.0) * 0.12 * rise, age * rise * (0.6 + 0.5 * mine.w), 0.0);
		size = step(mine.z, amount) * sin(3.1416 * age);
	}
	// Gira su sé stessa.
	float spin = (clock * 4.0 + mine.x * 40.0) * (mine.y - 0.5) * 2.0;
	VERTEX.xy = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * VERTEX.xy;
	VERTEX = VERTEX * size + move;
}

void fragment() {
	ALBEDO = left > 0.45 + 0.3 * mine.w ? hot : cool;
}
