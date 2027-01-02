// Un élite con le ossa: corrotto come nell'orda (stessa corruzione, letta dal disegno intero con UV2), e con
// tutto quello che un nemico fa vedere addosso: il lampo di chi è colpito, la luce della mira, lo scuro di chi
// è a terra, la pietra, la luce degli effetti vicini, la trasparenza nella raffica. I segni (tondini, rombo,
// tessere) restano nel riquadro dell'orda (enemy_disc.gdshader).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// I pezzi delle ossa, il disegno intero con le mipmap e i suoi occhi.
uniform sampler2D sprite : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D whole : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D eyes : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform float anim_time = 0.0;
#define CORRUPTION_SPRITE(p, which, lod) textureLod(whole, p, lod)
// Al posto dello strato: 1 se questo è il pezzo che si vede nel disegno (se no gli occhi si vedrebbero due volte).
#define CORRUPTION_EYE(p, which) (texture(eyes, p).r * which)
#define CORRUPTION_SIDE float(textureSize(whole, 0).x)
#include "res://shaders/corruption.gdshaderinc"
#include "res://shaders/rig_front.gdshaderinc"
#include "res://shaders/enemy_stone.gdshaderinc"
#include "res://shaders/enemy_seen.gdshaderinc"

uniform float mirror = 1.0;
// Dove sono i piedi nel mondo, e quanto è grande il disegno.
uniform vec3 feet = vec3(0.0);
uniform float side = 1.0;
// La tinta, come nell'orda: 1 = com'è, sotto è più scuro (a terra), sopra va verso il bianco (colpito, in mira).
uniform float light = 1.0;
uniform float petrified = 0.0;

varying vec3 lit;
varying flat float see_through;

void vertex() {
	float shown;
	lit = light_near(feet);
	see_through = burst_hides(feet, side, VIEW_MATRIX, shown);
}

void fragment() {
	if (torn_free(SCREEN_UV)) {
		discard;
	}
	vec4 texel = texture(sprite, UV);
	ivec2 cell = ivec2(FRAGCOORD.xy) % 4;
	if (texel.a < 0.5 || (see_through > 0.0 && DITHER[cell.y * 4 + cell.x] / 16.0 < see_through * see_through_share)) {
		discard;
	}
	float front = is_front(texel.rgb, UV2);
	vec3 body;
	float strength = light;
	if (petrified > 0.5) {
		body = stone(UV2, front, texel, feet.xz);
		// La pietra resta chiara anche rovesciata a terra.
		strength = max(light, 1.0);
	} else {
		body = corrupted_color(UV2, front, mirror, feet.xz);
	}
	ALBEDO = (strength > 1.0 ? mix(body, vec3(1.0), strength - 1.0) : body * strength) + lit;
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
