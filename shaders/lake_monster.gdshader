// Un mostro a ossa sul lago delle domande. Contro la luna è un'ombra coi bordi accesi e gli occhi che
// brillano; quello che si guarda (lit) prende i suoi colori. I pezzi stanno in un atlante: bordo e occhi si
// cercano sul disegno intero (UV2).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha, shadows_disabled;

uniform sampler2D sprite : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform bool flip = false;
uniform float lit = 0.0;
uniform vec3 shade_dark : source_color = vec3(0.055, 0.07, 0.10);
uniform vec3 shade_light : source_color = vec3(0.20, 0.24, 0.31);
uniform vec3 night : source_color = vec3(0.76, 0.82, 0.90);
uniform vec3 rim_color : source_color = vec3(0.62, 0.70, 0.78);
// Mai rossi: quelli sono dei nemici.
uniform vec3 eye_color : source_color = vec3(1.0, 0.80, 0.42);
// Gli occhi: x, y, raggio, in parti del disegno (0 = non c'è).
uniform vec4 eyes[6];
// Quanta luce ha il riflesso.
uniform float mirrored = 0.5;
uniform float dim = 1.0;
// Quanto è sparito nel buio (0-1): si sgrana a puntini.
uniform float gone = 0.0;

const float RIM_WIDTH = 0.012;

void fragment() {
	if (gone > 0.0 && fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy * 0.5), vec2(0.06711056, 0.00583715)))) < gone) {
		discard;
	}
	vec4 texel = texture(sprite, UV);
	vec4 drawn = texture(picture, UV2);
	float whole = drawn.a;
	float rim = 0.0;
	for (int k = -1; k <= 1; k++) {
		vec2 toward = vec2(float(k) * 0.8, -1.0) * RIM_WIDTH;
		rim += clamp(whole - texture(picture, UV2 + toward).a, 0.0, 1.0) * 0.34 + clamp(whole - texture(picture, UV2 + toward * 2.4).a, 0.0, 1.0) * 0.16;
	}
	float light = dot(texel.rgb, vec3(0.30, 0.55, 0.15));
	vec3 shadow = mix(shade_dark, shade_light, light) * dim;
	float shine = 0.0;
	for (int k = 0; k < 6; k++) {
		if (eyes[k].z > 0.0) {
			float off = length(UV2 - eyes[k].xy) / eyes[k].z;
			// Dentro brilla dove il disegno è chiaro, così la pupilla resta; attorno un alone corto.
			shine += (1.0 - smoothstep(0.75, 1.0, off)) * (0.35 + 1.5 * light) + 0.30 * exp(-off * 1.3);
		}
	}
	// Una palpebra chiusa non è più l'occhio del disegno: non brilla.
	shine *= 1.0 - smoothstep(0.10, 0.28, distance(texel.rgb, drawn.rgb));
	shadow += eye_color * shine;
	vec3 color = mix(shadow, texel.rgb * night, lit) + rim_color * rim * mix(0.9, 0.55, lit);
	ALBEDO = color * (CAMERA_POSITION_WORLD.y < 0.0 ? mirrored : 1.0);
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
