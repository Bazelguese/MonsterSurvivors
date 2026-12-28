// La corruzione dei nemici: lo sprite del mostro carino diventa una sagoma
// viola con gli occhi rossi. Resta solo la forma, quindi la creatura si
// riconosce; faccia, linee e colori dello sprite sono coperti (decisione di
// Davide del 2026-12-03: sui nemici solo viola e occhi rossi, nessun altro
// colore). Va incluso dopo l'uniform "sprites" (la pila degli sprite) e dopo
// enemy_anim.gdshaderinc (per anim_time, il tempo di gioco).
// Finché corruption_on è spento non cambia niente.
// I numeri arrivano da data/config/corruption.tres (CorruptionConfig e CorruptionStyle).
//
// Come lavora, in ordine:
// 1. la luce del corpo si prende dallo sprite molto sfocato (una mipmap
//    piccola): occhi, bocca e disegni spariscono, resta il chiaroscuro largo;
//    un filo di luce dall'alto a sinistra dà volume;
// 2. la luce diventa un velo sui tre viola dell'orda, con poco contrasto;
// 3. dentro il velo scorrono piano una macchia viola più scura e vene lilla
//    che pulsano: cambiano solo i toni del viola, il mostro sotto non si vede;
// 4. il bordo che prende luce, più forte dal lato della luce;
// 5. gli occhi rossi: SEMPRE, in ogni stadio (deciso da Davide il
//    2026-12-03), nessun numero li spegne; dove sono lo dice la maschera
//    degli occhi (CorruptionConfig.eye_mask);
// 6. il contorno scuro (non sopra gli occhi).

uniform bool corruption_on = false;
uniform vec3 horde_tones[3] : source_color;
uniform vec3 corruption_outline : source_color;
// Le maschere degli occhi, una per sprite, nello stesso ordine della pila.
// Chi ha un disegno solo (shaders/return_body.gdshader) scrive le sue tre letture prima dell'include.
#ifndef CORRUPTION_SPRITE
uniform sampler2DArray eye_masks : hint_default_black, filter_linear_mipmap;
#define CORRUPTION_SPRITE(p, which, lod) textureLod(sprites, vec3(p, which), lod)
#define CORRUPTION_EYE(p, which) texture(eye_masks, vec3(p, which)).r
#define CORRUPTION_SIDE float(textureSize(sprites, 0).x)
#endif
uniform vec3 eye_color : source_color = vec3(1.0, 0.1, 0.08);
uniform vec3 eye_hot_color : source_color = vec3(1.0, 0.65, 0.5);
uniform float eye_glow = 1.0;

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
uniform float blot_softness = 0.06;
uniform vec3 blot_edge_color : source_color = vec3(1.0);
uniform float blot_edge = 0.0;
uniform float vein_amount = 0.0;
uniform vec3 vein_color : source_color = vec3(1.0);
uniform float vein_scale = 6.0;
uniform float vein_width = 0.06;
uniform float vein_speed = 0.05;
uniform float vein_pulse_speed = 0.6;
// Il disegno di macchia e vene parte dalla posizione del nemico nel mondo,
// moltiplicata per questo numero: è stabile (non salta quando altri nemici
// muoiono) e scorre piano mentre il nemico cammina.
uniform float pattern_anchor_scale = 0.25;

uniform float outline_width = 0.0;
uniform float outline_strength = 0.0;
uniform float rim_width = 0.0;
uniform float rim_strength = 0.0;
uniform vec3 rim_color : source_color = vec3(1.0);
uniform float rim_light_side = 0.0;

const vec3 CORRUPTION_LUMA = vec3(0.299, 0.587, 0.114);
// Da dove arriva la luce, nelle coordinate dello schermo (in alto a sinistra).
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
// sprite; mirror vale -1 se lo sprite è specchiato (luce e disegno restano
// fermi sullo schermo); anchor è dove sta il nemico nel mondo (x, z).
vec3 corrupted_color(vec2 uv, float layer, float mirror, vec2 anchor) {
	// 1. Luce del corpo, dallo sprite sfocato: le fattezze non ci sono più.
	vec4 soft = CORRUPTION_SPRITE(uv, layer, feature_blur);
	float lum = dot(soft.rgb / max(soft.a, 0.01), CORRUPTION_LUMA);
	vec2 screen_uv = vec2((uv.x - 0.5) * mirror, uv.y - 0.5);
	lum += -dot(screen_uv, CORRUPTION_LIGHT) * light_slope;
	lum = (lum - 0.5) * tone_contrast + 0.5 + tone_lift;
	// 2. Velo sui tre viola.
	vec3 color = mix(horde_tones[0], horde_tones[1], smoothstep(tone_low - tone_softness, tone_low + tone_softness, lum));
	color = mix(color, horde_tones[2], smoothstep(tone_high - tone_softness, tone_high + tone_softness, lum));
	color *= body_brightness;
	// 3. Macchia e vene, solo toni di viola.
	vec2 offset = anchor * pattern_anchor_scale;
	vec2 pattern_uv = vec2(mirror > 0.0 ? uv.x : 1.0 - uv.x, uv.y);
	if (blot_amount > 0.0) {
		vec2 drift = vec2(anim_time * blot_speed, -anim_time * blot_speed * 0.7);
		float n = corruption_fbm(pattern_uv * blot_scale + drift + offset);
		float blot = smoothstep(blot_threshold - blot_softness * 0.5, blot_threshold + blot_softness, n);
		float rim_of_blot = 1.0 - smoothstep(0.0, 0.035, abs(n - blot_threshold));
		color = mix(color, blot_color, blot * blot_amount);
		color = mix(color, blot_edge_color, rim_of_blot * blot_edge);
	}
	if (vein_amount > 0.0) {
		float beat = 0.5 + 0.5 * sin(TAU * anim_time * vein_pulse_speed + dot(anchor, vec2(0.37, 0.61)));
		float v = corruption_noise(pattern_uv * vein_scale + offset * 1.6 + 11.0 + vec2(0.0, anim_time * vein_speed));
		float vein = 1.0 - smoothstep(vein_width * 0.5, vein_width, abs(v - 0.5));
		color = mix(color, vein_color * (0.6 + 0.6 * beat), vein * vein_amount);
	}
	// 4 e 6. Contorno scuro e bordo luminoso. Per non leggere lo sprite tante
	// volte si guarda la sua trasparenza sfocata (una mipmap grande quanto lo
	// spessore): vicino al bordo è meno piena. Il bordo luminoso guarda anche
	// un punto spostato verso la luce: se lì è vuoto, questo lato prende luce.
	float side_texels = CORRUPTION_SIDE;
	float edge = 0.0;
	if (outline_strength > 0.0) {
		float lod = log2(max(outline_width * side_texels, 1.0));
		edge = 1.0 - smoothstep(0.55, 0.95, CORRUPTION_SPRITE(uv, layer, lod).a);
	}
	float rim = 0.0;
	if (rim_strength > 0.0) {
		float lod = log2(max(rim_width * side_texels, 1.0));
		float around = CORRUPTION_SPRITE(uv, layer, lod).a;
		vec2 to_light = vec2(CORRUPTION_LIGHT.x * mirror, CORRUPTION_LIGHT.y);
		float lit_side = CORRUPTION_SPRITE(uv + to_light * rim_width, layer, lod).a;
		float all_round = 1.0 - smoothstep(0.45, 0.9, around);
		float toward_light = 1.0 - smoothstep(0.3, 0.8, lit_side);
		rim = mix(all_round, max(all_round * 0.35, toward_light * 1.3), rim_light_side);
	}
	color = mix(color, rim_color, clamp(rim * rim_strength, 0.0, 1.0));
	// 5. Gli occhi rossi, sempre.
	float eye = CORRUPTION_EYE(uv, layer);
	float eye_core = smoothstep(0.45, 0.55, eye);
	float eye_hot = smoothstep(0.78, 0.95, eye);
	color += eye_color * smoothstep(0.0, 0.5, eye) * (1.0 - eye_core) * max(eye_glow, 0.0);
	color = mix(color, mix(eye_color, eye_hot_color, eye_hot), eye_core);
	color = mix(color, corruption_outline, clamp(edge * outline_strength, 0.0, 1.0) * (1.0 - eye_core));
	return color;
}
