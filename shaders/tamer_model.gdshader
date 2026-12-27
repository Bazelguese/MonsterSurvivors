shader_type spatial;
render_mode unshaded, cull_back;
// Il domatore in 3D: il tessuto dipinto a pixel, il lato in ombra che affonda nel buio e un filo
// di luce fredda sul bordo, che lo stacca dal terreno scuro. Nessuna luce di Godot, come il resto del gioco. Numeri: data/config/tamer_model.tres.

uniform sampler2D cloth : source_color, filter_nearest_mipmap;
// Da dove arriva la luce, vista da chi guarda.
uniform vec3 light_from = vec3(-0.45, 0.75, 0.5);
uniform vec3 tone_dark : source_color = vec3(1.0);
uniform vec3 tone_middle : source_color = vec3(1.0);
uniform vec3 tone_light : source_color = vec3(1.0);
uniform float step_low = 0.4;
uniform float step_high = 0.7;
// Quanto è morbido il passaggio fra un tono e l'altro (poco = cartone animato).
uniform float step_soft = 0.02;
uniform vec3 rim_color : source_color = vec3(1.0);
uniform float rim_strength = 0.0;
uniform float rim_from = 0.7;
// Da dove arriva il filo di luce: di norma da dietro e dall'alto.
uniform vec3 rim_direction = vec3(0.5, 0.8, -0.2);
// Il lampo di quando è colpito: 0 = niente, 1 = tutto di quel colore.
uniform vec3 hit_color : source_color = vec3(1.0);
uniform float hit_flash = 0.0;
// Una tinta che resta (l'Abbraccio della medusa): l'alfa dice quanta.
uniform vec4 tint : source_color = vec4(0.0);
// Più vicino di così alla camera si dissolve a quadretti (la mappa: gli si passa sopra la spalla). 0 = mai.
uniform float near_fade = 0.0;

void fragment() {
	if (near_fade > 0.0) {
		ivec2 cell = ivec2(FRAGCOORD.xy / 3.0) % 4;
		int step_of = ((cell.x ^ cell.y) & 1) * 8 + (cell.y & 1) * 4 + (((cell.x ^ cell.y) >> 1) & 1) * 2 + ((cell.y >> 1) & 1);
		if (clamp((length(VERTEX) - near_fade) / (near_fade * 0.15) + 1.0, 0.0, 1.0) <= (float(step_of) + 0.5) / 16.0) {
			discard;
		}
	}
	vec3 n = normalize(NORMAL);
	float lit = dot(n, normalize(light_from)) * 0.5 + 0.5;
	vec3 tone = mix(tone_dark, tone_middle, smoothstep(step_low - step_soft, step_low + step_soft, lit));
	tone = mix(tone, tone_light, smoothstep(step_high - step_soft, step_high + step_soft, lit));
	vec4 paint = texture(cloth, UV);
	// Il tessuto dice anche cosa brilla da solo: gli occhi nel cappuccio (alfa a metà).
	float glows = 1.0 - step(0.75, paint.a);
	vec3 color = paint.rgb * mix(tone, vec3(1.0), glows);
	// Una falda che sventola può avere la normale di taglio pur essendo di faccia: conta anche com'è
	// girata davvero la faccia, se no si accenderebbe tutta.
	vec3 flat_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float edge = 1.0 - min(abs(dot(n, normalize(VIEW))), 1.0);
	edge = min(edge, 1.3 - abs(dot(flat_n, normalize(VIEW))));
	float from_above = clamp(dot(n, normalize(rim_direction)) * 1.6, 0.0, 1.0);
	color += rim_color * smoothstep(rim_from, 1.0, edge) * from_above * rim_strength * (0.3 + paint.rgb * 1.4) * (1.0 - glows);
	color = mix(color, tint.rgb, tint.a);
	ALBEDO = mix(color, hit_color, hit_flash);
}
