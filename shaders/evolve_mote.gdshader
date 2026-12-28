// Le scintille e i petali di luce dell'evoluzione. Prima salgono dal prato e gli girano attorno fino al cuore;
// quando la luce si apre volano via, e le scintille continuano a salire mentre i petali scendono piano.
// Ogni copia sa da sé dove sta, dal suo numero e dall'orologio: saltando la scena non resta niente.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float clock = 0.0;
// Il cuore del mostro e quanto è grande (unità).
uniform vec3 heart = vec3(0.0, 1.0, 0.0);
uniform float tall = 2.0;
// Quante arrivano (0-1); da quanti secondi si è aperta (sotto zero = non ancora), quanto vivono dopo.
uniform float amount = 0.0;
uniform float burst = -1.0;
uniform float life = 2.4;
uniform bool petals = false;
uniform vec3 hot : source_color;
uniform vec3 cool : source_color;

varying flat float tone;

void vertex() {
	vec4 mine = INSTANCE_CUSTOM;
	float way = mine.x * 6.2832;
	vec3 at = heart;
	float size = 0.0;
	tone = mine.w;
	if (burst < 0.0) {
		float age = fract(clock * (0.42 + 0.3 * mine.y) + mine.z);
		float near = age * age * (3.0 - 2.0 * age);
		float turned = way + near * 3.4;
		float round_ = mix(0.75 + 0.7 * mine.w, 0.05, near) * tall;
		at = vec3(sin(turned) * round_, mix(0.06 * tall, heart.y, sqrt(near)), cos(turned) * round_ * 0.7);
		size = step(mine.y, amount) * sin(3.1416 * sqrt(age)) * 0.9;
	} else {
		float t = burst;
		float mine_life = life * (0.55 + 0.45 * mine.z);
		float left = clamp(1.0 - t / mine_life, 0.0, 1.0);
		float up = mine.w * 1.3 - 0.3;
		vec3 out_ = vec3(sin(way), up, cos(way) * 0.6);
		at += out_ * tall * (0.55 + 0.75 * mine.y) * (1.0 - exp(-t * 3.0));
		if (petals) {
			at.x += sin(t * 2.3 + way * 3.0) * 0.1 * tall * min(t, 1.0);
			at.y = max(at.y - 0.34 * tall * max(t - 0.25, 0.0) * (0.6 + 0.6 * mine.y), 0.03);
			size = smoothstep(0.0, 0.08, t) * smoothstep(0.0, 0.25, left);
		} else {
			at.y = max(at.y, 0.05) + 0.16 * tall * t;
			size = smoothstep(0.0, 0.05, t) * left * (0.65 + 0.35 * sin(clock * 11.0 + way * 5.0));
		}
	}
	float spin = petals ? clock * (1.0 + mine.y * 1.6) + way : (mine.x - 0.5) * 0.5;
	vec3 shape = VERTEX * size;
	if (petals) {
		shape.x *= cos(clock * (2.0 + mine.z * 2.0) + way);
	}
	shape.xy = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * shape.xy;
	VERTEX = shape + at;
}

void fragment() {
	ALBEDO = tone > 0.5 ? hot : cool;
}
