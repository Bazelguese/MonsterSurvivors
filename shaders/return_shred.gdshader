// I brandelli di corruzione che si staccano da un élite battuto: pezzi strappati, viola scuro con l'orlo lilla,
// che si gonfiano, salgono ondeggiando e si consumano dal bordo. Ogni copia sa da sé quando parte.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float clock = 0.0;
// In quanti secondi si staccano tutti, e quanto è grande il mostro.
uniform float seconds = 0.65;
uniform float tall = 2.0;
uniform vec3 color : source_color;
uniform vec3 edge : source_color;

varying flat vec4 mine;
varying flat float age;

void vertex() {
	mine = INSTANCE_CUSTOM;
	float life = 0.55 + 0.5 * mine.y;
	age = (clock - mine.x * seconds * 0.8) / life;
	float shown = step(0.0, age) * step(age, 1.0);
	float size = tall * (0.16 + 0.2 * mine.z) * mix(0.6, 1.25, sqrt(clamp(age, 0.0, 1.0))) * shown;
	float turn = (mine.w - 0.5) * 1.6 + sin(age * 4.0 + mine.x * 6.28) * 0.35;
	vec2 shape = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy * size;
	float up = age * age * 0.5 + age * 0.35;
	VERTEX = vec3(shape, VERTEX.z) + vec3(sin(age * 5.0 + mine.w * 6.28) * 0.07 * tall * age, up * tall * (0.45 + 0.35 * mine.y), 0.0);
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

void fragment() {
	// Un lembo stretto, con la punta in alto, sfilacciato come stoffa bruciata.
	float high = 1.0 - UV.y;
	vec2 at = vec2((UV.x - 0.5 + (noise(vec2(high * 3.0, mine.x * 40.0)) - 0.5) * 0.35) * mix(2.6, 6.5, high * high), (high - 0.42) * 1.9);
	float torn = noise(vec2(UV.x * 7.0, UV.y * 3.5 + age * 1.5) + mine.xy * 40.0) * 0.65 + noise(UV * 13.0 + mine.zw * 40.0) * 0.35;
	float left = 1.12 - length(at) - torn * 0.6 - age * 0.55;
	if (left < 0.0) {
		discard;
	}
	ALBEDO = mix(edge, color, smoothstep(0.03, 0.1, left));
}
