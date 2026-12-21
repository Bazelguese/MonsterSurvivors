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

#include "res://shaders/corruption.gdshaderinc"

void fragment() {
	vec2 uv = vec2(mirrored > 0.0 ? UV.x : 1.0 - UV.x, UV.y);
	vec4 texel = texture(sprites, vec3(uv, 0.0));
	ALBEDO = mix(corrupted_color(uv, 0.0, mirrored, vec2(0.0)), vec3(1.0), clamp(flash, 0.0, 1.0));
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
