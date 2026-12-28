shader_type canvas_item;
// Filtro sullo schermo in stile HD-2D: legge il gioco già disegnato (solo il
// mondo 3D: sta sotto l'interfaccia) e lo ridisegna con sfocatura a modellino,
// bagliore, colori caldi, angoli scuri e, in Focus, una pozza di luce.

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
// Sfocatura: nitida attorno a sharp_center (altezza sullo schermo, 0 = in alto).
uniform float sharp_center = 0.5;
uniform float sharp_half_height = 0.2;
uniform float blur_ramp = 0.3;
uniform float blur_pixels = 0.0;
// Bagliore.
uniform float bloom_threshold = 0.7;
uniform float bloom_strength = 0.0;
uniform float bloom_pixels = 10.0;
// Colore.
uniform vec3 tint = vec3(1.0);
uniform float saturation = 1.0;
uniform float contrast = 1.0;
uniform float vignette = 0.0;
// Pozza di luce: centro sullo schermo (0-1), raggio in altezze dello schermo.
uniform vec2 spot_center = vec2(0.5);
// La pozza può essere allungata: un segmento da spot_center a spot_end.
uniform vec2 spot_end = vec2(0.5);
uniform float spot_radius = 0.2;
uniform float spot_amount = 0.0;
uniform float spot_dim = 0.0;
uniform float spot_desaturate = 0.0;
uniform vec3 spot_color = vec3(1.0);
// Nella scena dell'evoluzione quello che è già rosso acceso (gli occhi dell'orda) non si scurisce.
uniform float spare_red = 0.0;
// La luna si spegne su tutto (il boss che arriva col buio); anche qui i rossi accesi restano.
uniform float dimmed = 0.0;
uniform float spot_warmth = 0.0;
// Fotogramma d'impatto (2026-12-04): per un istante l'immagine diventa a due
// toni, nero e il colore dell'elemento del colpo.
uniform float impact = 0.0;
uniform vec3 impact_color = vec3(1.0);
uniform float impact_threshold = 0.4;

const int TAPS = 12;
// Punti sparsi in un cerchio di raggio 1 (disco di Poisson).
const vec2 DISK[12] = vec2[12](
	vec2(-0.326, -0.406), vec2(-0.840, -0.074), vec2(-0.696, 0.457), vec2(-0.203, 0.621),
	vec2(0.962, -0.195), vec2(0.473, -0.480), vec2(0.519, 0.767), vec2(0.185, -0.893),
	vec2(0.507, 0.064), vec2(0.896, 0.412), vec2(-0.322, -0.933), vec2(-0.792, -0.598));

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 pixel = SCREEN_PIXEL_SIZE;
	vec3 color = texture(screen, uv).rgb;
	// Sfocatura a modellino.
	float away = max(abs(uv.y - sharp_center) - sharp_half_height, 0.0);
	float blur = blur_pixels * smoothstep(0.0, blur_ramp, away);
	if (blur > 0.25) {
		vec3 sum = color;
		for (int k = 0; k < TAPS; k++) {
			sum += texture(screen, uv + DISK[k] * blur * pixel).rgb;
		}
		color = sum / float(TAPS + 1);
	}
	// Bagliore: le cose luminose attorno si spandono sopra.
	if (bloom_strength > 0.001) {
		vec3 glow = vec3(0.0);
		for (int k = 0; k < TAPS; k++) {
			// Un punto sì e uno no più vicino: due anelli con la metà dei campioni.
			float reach = (k % 2 == 0) ? 0.45 : 1.0;
			vec3 near = texture(screen, uv + DISK[k] * bloom_pixels * reach * pixel).rgb;
			glow += near * smoothstep(bloom_threshold, 1.0, luma(near)) * (1.6 - reach);
		}
		color += glow / float(TAPS) * bloom_strength;
	}
	// Colore.
	color = mix(vec3(luma(color)), color, saturation);
	color = (color - 0.5) * contrast + 0.5;
	color *= tint;
	// Pozza di luce: fuori si scurisce e perde colore, dentro si scalda.
	float aspect = pixel.y / pixel.x;
	vec2 along = (spot_end - spot_center) * vec2(aspect, 1.0);
	vec2 from_start = (uv - spot_center) * vec2(aspect, 1.0);
	float share = clamp(dot(from_start, along) / max(dot(along, along), 1e-6), 0.0, 1.0);
	vec2 from_spot = from_start - along * share;
	float outside = smoothstep(spot_radius, spot_radius * 1.9, length(from_spot)) * spot_amount;
	outside *= 1.0 - spare_red * smoothstep(0.35, 0.6, color.r - max(color.g, color.b));
	color = mix(color, vec3(luma(color)), outside * spot_desaturate);
	color *= 1.0 - outside * spot_dim;
	color = mix(color, color * spot_color * 1.15, (1.0 - outside) * spot_amount * spot_warmth);
	color *= 1.0 - dimmed * (1.0 - smoothstep(0.3, 0.55, color.r - max(color.g, color.b)));
	// Angoli scuri.
	float corner = length((uv - 0.5) * vec2(aspect, 1.0));
	color *= 1.0 - smoothstep(0.35, 1.05, corner) * vignette;
	if (impact > 0.0) {
		float bright = smoothstep(impact_threshold - 0.05, impact_threshold + 0.05, luma(color));
		vec3 two_tone = mix(vec3(0.02, 0.02, 0.03), mix(impact_color, vec3(1.0), 0.35) * 1.2, bright);
		color = mix(color, two_tone, impact);
	}
	COLOR = vec4(max(color, vec3(0.0)), 1.0);
}
