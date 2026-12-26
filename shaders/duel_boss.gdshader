// Il boss del duello (docs/PIANO_BOSS.md): uno sprite solo, corrotto come i
// nemici dell'orda (sagoma viola, occhi sempre rossi). Usa la stessa
// corruzione dei nemici, shaders/corruption.gdshaderinc, con una pila di un
// solo sprite. I numeri arrivano da data/config/corruption.tres.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;

// La pila degli sprite: qui ce n'è uno solo, al piano 0.
uniform sampler2DArray sprites : source_color, filter_linear_mipmap;
// Il tempo, per il velo che si muove (lo aggiorna la scena del duello).
uniform float anim_time = 0.0;
// -1 se lo sprite è specchiato in orizzontale.
uniform float mirrored = 1.0;
// Lampo bianco quando il boss è colpito (0 = niente, 1 = tutto bianco).
uniform float flash = 0.0;
// Quanto si è dissolto (il boss vinto): a scacchi di pixel, gli occhi per ultimi.
uniform float dissolve = 0.0;
// Quanto è arrabbiato (0-1): si arrossa. Lo usa il gigante della brughiera.
uniform float anger = 0.0;

// La parte del corpo che sta davanti (la testa a martello dello Squalo): nella sagoma si
// perderebbe, quindi ha il suo bordo di luce e un'ombra dietro. Nera = non ce n'è.
uniform sampler2D front_shape : hint_default_black, filter_linear_mipmap;

#include "res://shaders/corruption.gdshaderinc"
#include "res://shaders/duel_light.gdshaderinc"

// Il filo di luce della luna, che gli sta alle spalle.
uniform vec3 moon_color : source_color = vec3(0.80, 0.74, 1.0);

varying flat vec3 glow;

void vertex() {
	glow = light_at(MODEL_MATRIX[3].xz);
}

void fragment() {
	vec2 uv = vec2(mirrored > 0.0 ? UV.x : 1.0 - UV.x, UV.y);
	vec4 texel = texture(sprites, vec3(uv, 0.0));
	vec3 color = corrupted_color(uv, 0.0, mirrored, vec2(0.0));
	// In controluce il corpo è più scuro; gli occhi no, restano rossi.
	float eyes = texture(eye_masks, vec3(uv, 0.0)).r;
	color *= mix(0.50 + 0.25 * (1.0 - UV.y), 1.0, clamp(eyes * 3.0, 0.0, 1.0));
	float in_front = texture(front_shape, uv).r;
	float behind = (1.0 - in_front) * smoothstep(0.05, 0.6, textureLod(front_shape, uv, 4.0).r);
	float front_edge = in_front * (1.0 - smoothstep(0.55, 0.95, textureLod(front_shape, uv, 2.0).r));
	color = mix(color * (1.0 - 0.6 * behind), rim_color * 0.8, front_edge * 0.75 * (1.0 - clamp(eyes * 3.0, 0.0, 1.0)));
	float back = clamp(texel.a - texture(sprites, vec3(uv + vec2(0.006, -0.011), 0.0)).a, 0.0, 1.0);
	float front = clamp(texel.a - texture(sprites, vec3(uv + vec2(-0.02, 0.006), 0.0)).a, 0.0, 1.0);
	color += moon_color * back * 0.6 + glow * (front * 1.6 + texel.rgb * 0.5 + 0.12) * (1.0 - eyes);
	color = mix(color, color * vec3(1.0, 0.42, 0.42) + vec3(0.05, 0.0, 0.0), anger * (1.0 - eyes));
	ALBEDO = mix(color, vec3(1.0), clamp(flash, 0.0, 1.0));
	ALPHA = texel.a;
	if (dissolve > 0.0) {
		vec2 cell = floor(uv * 72.0) / 72.0;
		float lasts = mix(corruption_noise(cell * 9.0) * 0.55 + corruption_hash(cell * 91.0) * 0.3, 0.97, clamp(eyes * 3.0, 0.0, 1.0));
		ALBEDO = mix(ALBEDO, vec3(1.5, 0.75, 1.7), smoothstep(0.12, 0.0, lasts - dissolve) * (1.0 - eyes));
		ALPHA *= step(dissolve, lasts);
	}
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
