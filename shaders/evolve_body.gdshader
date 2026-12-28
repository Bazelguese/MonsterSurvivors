// Un corpo nella scena dell'evoluzione. Quello di prima brucia dai piedi in su e resta di cenere, con le
// vene di brace; poi si sfalda. Quello nuovo esce tutto acceso, e il fuoco si ritira nei suoi punti (marks).
// Tutto si conta sul disegno intero (UV2), quindi segue il corpo comunque si muova.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D sprite : source_color, filter_linear_mipmap, repeat_disable;
// La cima della figura nel disegno (0 = in alto); i piedi stanno in fondo.
uniform float top = 0.0;
uniform float clock = 0.0;
uniform vec3 ramp[4] : source_color;
uniform vec3 husk_dark : source_color;
uniform vec3 husk_light : source_color;
// Fin dove è bruciato (0 = niente, 1 = tutto), quanto sono accese le vene, quanto si è sfaldato.
uniform float burn = 0.0;
uniform float veins = 0.0;
uniform float crumble = 0.0;
// Quanto è ancora acceso il corpo nuovo (1 = tutto, 0 = solo i punti) e quanto brillano i punti.
uniform float heat = 0.0;
uniform float mark_glow = 0.0;
uniform vec3 marks[6];
uniform int mark_count = 0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.6 + noise(p * 2.1 + 11.0) * 0.3 + noise(p * 4.3 + 23.0) * 0.1;
}

// Dal più scuro al più acceso, a gradini netti come nel disegno.
vec3 flame(float k) {
	return k > 0.75 ? ramp[3] : k > 0.5 ? ramp[2] : k > 0.25 ? ramp[1] : ramp[0];
}

void fragment() {
	vec4 texel = texture(sprite, UV);
	if (texel.a < 0.5) {
		discard;
	}
	vec3 color = texel.rgb;
	float light = dot(color, vec3(0.299, 0.587, 0.114));
	float high = (1.0 - UV2.y) / max(1.0 - top, 0.01);
	float grain = fbm(UV2 * 11.0);
	if (burn > 0.0) {
		float line = burn * 1.35 - 0.12 - high - (grain - 0.5) * 0.34;
		if (line > 0.0) {
			// La cenere tiene il disegno, a tre toni; le vene corrono dove il rumore cambia segno.
			float crust = fbm(UV2 * 26.0 + 60.0);
			float tone = floor((sqrt(light) * 0.75 + (crust - 0.5) * 0.55 + 0.12) * 5.0) / 5.0;
			vec3 ash = mix(husk_dark, husk_light, clamp(tone, 0.0, 1.0));
			ash = mix(husk_dark * 0.6, ash, smoothstep(0.008, 0.02, abs(fbm(UV2 * 8.0 + 80.0) - 0.48)));
			float vein = 1.0 - smoothstep(0.0, 0.05, abs(fbm(UV2 * 8.0 + 40.0) - 0.5));
			float pulse = 0.75 + 0.25 * sin(clock * 5.0 + grain * 9.0);
			ash = mix(ash, mix(ramp[1], ramp[2], veins * 0.6), vein * clamp(veins, 0.0, 1.0) * pulse);
			ash += ramp[1] * max(veins - 1.0, 0.0) * 0.5;
			color = line < 0.045 ? ramp[3] : line < 0.1 ? ramp[2] : line < 0.17 ? ramp[1] : ash;
		} else if (line > -0.1) {
			// Appena sopra, il calore che sale.
			color = mix(color, ramp[1], 0.45 * (1.0 + line * 10.0));
		}
	}
	if (crumble > 0.0) {
		float gone = crumble * 1.7 - (1.0 - high) * 0.55 - fbm(UV2 * 16.0 + 7.0);
		if (gone > 0.0) {
			discard;
		}
		color = gone > -0.05 ? ramp[3] : gone > -0.12 ? ramp[2] : color;
	}
	if (mark_count > 0) {
		float near = 9.0;
		for (int k = 0; k < mark_count; k++) {
			near = min(near, distance(UV2, marks[k].xy) - marks[k].z);
		}
		float lick = fbm(vec2(UV2.x * 9.0, UV2.y * 7.0 + clock * 3.2));
		float edge = heat * 1.05 - near - lick * 0.22 * step(0.001, heat);
		if (heat > 0.0 && edge > 0.0) {
			float k = lick * 0.9 + light * 0.45;
			color = edge < 0.03 ? ramp[3] : mix(flame(k), color, 0.18);
		}
		color += ramp[2] * mark_glow * smoothstep(0.05, -0.05, near) * (0.4 + 0.6 * lick) * 0.6;
	}
	ALBEDO = color;
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
