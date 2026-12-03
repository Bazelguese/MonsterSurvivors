// La corruzione dei nemici: lo sprite del mostro carino diventa viola, perde le
// fattezze (faccia, occhi, colori) e tiene acceso solo un dettaglio del colore
// del suo elemento, l'"accento". Resta la sagoma, quindi la creatura si
// riconosce. Va incluso dopo l'uniform "sprites" (la pila degli sprite) e dopo
// enemy_anim.gdshaderinc (per anim_time, il tempo di gioco).
// Finché corruption_on è spento non cambia niente.
// I numeri arrivano da data/config/corruption.tres (CorruptionConfig e
// CorruptionStyle): le tre varianti sono lo stesso shader con numeri diversi.
//
// Come lavora, in ordine:
// 1. la luce del corpo si prende in buona parte dallo sprite sfocato (una
//    mipmap più piccola): così occhi, bocca e disegni spariscono, resta il
//    chiaroscuro largo; un filo di luce dall'alto a sinistra dà volume;
// 2. la luce diventa uno dei tre viola dell'orda;
// 3. (se acceso) una macchia di corruzione che si muove piano e vene che pulsano;
// 4. il bordo che prende luce, più forte dal lato della luce;
// 5. l'accento: dove la maschera dell'elemento è accesa (vedi
//    CorruptionConfig.accent_mask) torna il colore dell'elemento, preso dalla
//    sua scala; può pulsare e avere un alone;
// 6. gli occhi rossi, sopra il velo e sopra l'accento: SEMPRE, in ogni
//    variante e stadio (deciso da Davide il 2026-12-03), nessun numero li
//    spegne; dove sono lo dice la maschera degli occhi (CorruptionConfig.eye_mask);
// 7. il contorno scuro, sopra tutto.

uniform bool corruption_on = false;
// Le maschere dell'accento, una per sprite, nello stesso ordine della pila.
uniform sampler2DArray accents : hint_default_black, filter_linear_mipmap;
uniform vec3 horde_tones[3] : source_color;
uniform vec3 corruption_outline : source_color;
// Le scale dell'accento per ogni elemento (il primo posto è "nessuno").
uniform vec3 accent_dark[9] : source_color;
uniform vec3 accent_mid[9] : source_color;
uniform vec3 accent_light[9] : source_color;
// Le maschere degli occhi, una per sprite, nello stesso ordine della pila.
uniform sampler2DArray eye_masks : hint_default_black, filter_linear_mipmap;
uniform vec3 eye_color : source_color = vec3(1.0, 0.1, 0.08);
uniform vec3 eye_hot_color : source_color = vec3(1.0, 0.65, 0.5);
uniform float eye_glow = 1.0;

uniform float feature_cover = 0.0;
uniform float feature_blur = 0.0;
uniform float light_slope = 0.0;
uniform float tone_contrast = 1.0;
uniform float tone_lift = 0.0;
uniform float tone_low = 0.33;
uniform float tone_high = 0.66;
uniform float tone_softness = 0.02;
uniform float body_brightness = 1.0;

uniform float blot_amount = 0.0;
uniform vec3 blot_color : source_color = vec3(0.0);
uniform float blot_scale = 3.0;
uniform float blot_speed = 0.1;
uniform float blot_threshold = 0.55;
// Quanto è sfumato il bordo della macchia (più alto = più morbido).
uniform float blot_softness = 0.06;
uniform vec3 blot_edge_color : source_color = vec3(1.0);
uniform float blot_edge = 0.0;
uniform float vein_amount = 0.0;
uniform vec3 vein_color : source_color = vec3(1.0);
uniform float vein_scale = 6.0;
uniform float vein_width = 0.06;
uniform float vein_speed = 0.05;
// Da dove parte il disegno di macchia e vene per ogni nemico. Più di 0: dalla
// sua posizione nel mondo (per questo numero), che è stabile e cambia piano
// mentre cammina, così il disegno scorre senza salti anche quando altri nemici
// muoiono. 0: dal numero del nemico nel MultiMesh (salta quando cambia).
uniform float pattern_anchor_scale = 0.0;

uniform float outline_width = 0.0;
uniform float outline_strength = 0.0;
uniform float rim_width = 0.0;
uniform float rim_strength = 0.0;
uniform vec3 rim_color : source_color = vec3(1.0);
uniform float rim_light_side = 0.0;

uniform float accent_threshold = 0.5;
uniform float accent_softness = 0.05;
uniform float accent_glow = 1.0;
uniform float accent_detail = 0.5;
uniform float accent_pulse = 0.0;
uniform float accent_pulse_speed = 1.0;
uniform float accent_halo = 0.0;
uniform float accent_halo_blur = 1.5;

const vec3 CORRUPTION_LUMA = vec3(0.299, 0.587, 0.114);
// Gli 8 vicini guardati per contorno e bordo luminoso.
const vec2 CORRUPTION_RING[8] = vec2[](vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0),
		vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071), vec2(0.7071, -0.7071), vec2(-0.7071, -0.7071));
// Da dove arriva la luce, nelle coordinate dello sprite (in alto a sinistra).
const vec2 CORRUPTION_LIGHT = vec2(-0.7071, -0.7071);

float corruption_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Rumore morbido fra 0 e 1.
float corruption_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = corruption_hash(i);
	float b = corruption_hash(i + vec2(1.0, 0.0));
	float c = corruption_hash(i + vec2(0.0, 1.0));
	float d = corruption_hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float corruption_fbm(vec2 p) {
	return corruption_noise(p) * 0.65 + corruption_noise(p * 2.03 + 17.0) * 0.35;
}

// Il colore corrotto di un punto dello sprite. uv è già specchiato come lo
// sprite; mirror vale -1 se lo sprite è specchiato (la luce resta in alto a
// sinistra sullo schermo); element è il primo elemento del nemico (0 = nessuno);
// seed è un numero diverso per ogni nemico; anchor è dove sta nel mondo (x, z).
vec3 corrupted_color(vec2 uv, float layer, vec4 texel, int element, float mirror, float seed, vec2 anchor) {
	// 1. Luce del corpo, con le fattezze coperte.
	float sharp = dot(texel.rgb, CORRUPTION_LUMA);
	vec4 soft = textureLod(sprites, vec3(uv, layer), feature_blur);
	float blurred = dot(soft.rgb / max(soft.a, 0.01), CORRUPTION_LUMA);
	float lum = mix(sharp, blurred, feature_cover);
	vec2 screen_uv = vec2((uv.x - 0.5) * mirror, uv.y - 0.5);
	lum += -dot(screen_uv, CORRUPTION_LIGHT) * light_slope;
	lum = (lum - 0.5) * tone_contrast + 0.5 + tone_lift;
	// 2. Tre viola.
	vec3 color = mix(horde_tones[0], horde_tones[1], smoothstep(tone_low - tone_softness, tone_low + tone_softness, lum));
	color = mix(color, horde_tones[2], smoothstep(tone_high - tone_softness, tone_high + tone_softness, lum));
	color *= body_brightness;
	// Il battito dell'accento (e delle vene).
	// Il punto di partenza del disegno di questo nemico, e il disegno guarda lo
	// schermo (non si capovolge quando il nemico si gira).
	bool anchored = pattern_anchor_scale > 0.0;
	vec2 offset = anchored ? anchor * pattern_anchor_scale : vec2(seed * 3.17);
	float phase = anchored ? dot(anchor, vec2(0.37, 0.61)) : seed * 2.39;
	vec2 pattern_uv = vec2(mirror > 0.0 ? uv.x : 1.0 - uv.x, uv.y);
	float beat = 0.5 + 0.5 * sin(TAU * anim_time * accent_pulse_speed + phase);
	// 3. Macchia che si muove e vene.
	if (blot_amount > 0.0) {
		vec2 drift = vec2(anim_time * blot_speed, -anim_time * blot_speed * 0.7);
		float n = corruption_fbm(pattern_uv * blot_scale + drift + offset);
		float blot = smoothstep(blot_threshold - blot_softness * 0.5, blot_threshold + blot_softness, n);
		float rim_of_blot = 1.0 - smoothstep(0.0, 0.035, abs(n - blot_threshold));
		color = mix(color, blot_color, blot * blot_amount);
		color = mix(color, blot_edge_color, rim_of_blot * blot_edge);
	}
	if (vein_amount > 0.0) {
		float v = corruption_noise(pattern_uv * vein_scale + offset * 1.6 + 11.0 + vec2(0.0, anim_time * vein_speed));
		float vein = 1.0 - smoothstep(vein_width * 0.5, vein_width, abs(v - 0.5));
		color = mix(color, vein_color * (0.6 + 0.6 * beat), vein * vein_amount);
	}
	// 4 e 6. Contorno scuro e bordo luminoso, guardando quanto è pieno attorno.
	float edge = 0.0;
	float rim = 0.0;
	for (int k = 0; k < 8; k++) {
		vec2 dir = CORRUPTION_RING[k];
		if (outline_strength > 0.0) {
			float a = textureLod(sprites, vec3(uv + dir * outline_width, layer), 0.0).a;
			edge = max(edge, 1.0 - a);
		}
		if (rim_strength > 0.0) {
			float a = textureLod(sprites, vec3(uv + dir * rim_width, layer), 0.0).a;
			vec2 screen_dir = vec2(dir.x * mirror, dir.y);
			float side = mix(1.0, clamp(dot(screen_dir, CORRUPTION_LIGHT) * 1.6 + 0.2, 0.0, 1.5), rim_light_side);
			rim = max(rim, (1.0 - a) * side);
		}
	}
	color = mix(color, rim_color, clamp(rim * rim_strength, 0.0, 1.0));
	// 5. L'accento dell'elemento.
	if (element > 0) {
		float mask = texture(accents, vec3(uv, layer)).r;
		float accent = smoothstep(accent_threshold - accent_softness, accent_threshold + accent_softness, mask);
		float glow = accent_glow * (1.0 - accent_pulse + accent_pulse * beat * 2.0);
		// Il chiaroscuro dello sprite dentro l'accento, mai troppo scuro (sul
		// viola scuro un accento scuro diventa fango).
		float shade = mix(0.65, 0.35 + 0.65 * smoothstep(0.1, 0.8, sharp), accent_detail);
		vec3 tone = shade < 0.5 ? mix(accent_dark[element], accent_mid[element], shade * 2.0)
				: mix(accent_mid[element], accent_light[element], shade * 2.0 - 1.0);
		if (accent_halo > 0.0) {
			float wide = textureLod(accents, vec3(uv, layer), accent_halo_blur).r;
			float halo = smoothstep(accent_threshold * 0.55, accent_threshold, wide) * (1.0 - accent);
			color += accent_mid[element] * halo * accent_halo * (1.0 - accent_pulse + accent_pulse * beat * 2.0);
		}
		// Più acceso, ma senza cambiare tinta: nessun canale oltre 1 (il fuoco
		// non deve diventare giallo); il bagliore lo aggiunge il filtro HD-2D.
		vec3 lit_tone = tone * glow;
		lit_tone /= max(1.0, max(lit_tone.r, max(lit_tone.g, lit_tone.b)));
		color = mix(color, lit_tone, accent);
	}
	// 6. Gli occhi rossi, sempre.
	float eye = texture(eye_masks, vec3(uv, layer)).r;
	float eye_core = smoothstep(0.45, 0.55, eye);
	float eye_hot = smoothstep(0.78, 0.95, eye);
	color += eye_color * smoothstep(0.0, 0.5, eye) * (1.0 - eye_core) * max(eye_glow, 0.0);
	color = mix(color, mix(eye_color, eye_hot_color, eye_hot), eye_core);
	color = mix(color, corruption_outline, clamp(edge * outline_strength, 0.0, 1.0) * (1.0 - eye_core));
	return color;
}
