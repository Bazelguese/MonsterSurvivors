// Un élite battuto che torna piccolo, a ossa: corrotto come nell'orda (stessa corruzione, letta dal disegno
// intero con UV2). A ogni battito si strizza verso il cuore, come uno straccio, e diventa inchiostro col bordo
// lilla; gli occhi restano accesi. Col patto il viola si stacca dal basso e tornano i colori.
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
#include "res://shaders/torn.gdshaderinc"

uniform float mirror = 1.0;
uniform vec2 anchor = vec2(0.0);
// Quanto è strizzato (sotto zero = gonfio), da che parte vanno le pieghe, e dov'è il cuore nel corpo.
uniform float crush = 0.0;
uniform float fold = 0.0;
uniform vec2 heart = vec2(0.0, 0.4);
// Quanto è inchiostro (0-1), quanto si è liberato (0-1), quanto è sparito (0-1, a puntini).
uniform float dark = 0.0;
uniform float clean = 0.0;
uniform float gone = 0.0;
uniform vec3 ink : source_color = vec3(0.03, 0.01, 0.06);

const float DOTS[16] = { 0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0 };

void vertex() {
	vec2 from = VERTEX.xy - heart;
	float far = length(from);
	float around = atan(from.y, from.x);
	float pleats = sin(around * 5.0 + fold) * 0.55 + sin(around * 9.0 - fold * 1.7) * 0.45;
	float pull = crush * (0.5 + 0.28 * pleats * step(0.0, crush)) * smoothstep(0.0, 0.25, far);
	float twist = max(crush, 0.0) * 1.5 * far;
	from = mat2(vec2(cos(twist), sin(twist)), vec2(-sin(twist), cos(twist))) * from;
	VERTEX.xy = heart + from * (1.0 - pull);
}

void fragment() {
	vec4 texel = texture(sprite, UV);
	ivec2 dot_ = ivec2(FRAGCOORD.xy) % 4;
	if (texel.a < 0.5 || (DOTS[dot_.y * 4 + dot_.x] + 0.5) / 16.0 < gone) {
		discard;
	}
	float front = is_front(texel.rgb, UV2);
	vec3 color = corrupted_color(UV2, front, mirror, anchor);
	float eye = CORRUPTION_EYE(UV2, front);
	if (dark > 0.0) {
		float around = textureLod(whole, UV2, log2(CORRUPTION_SIDE * 0.035)).a;
		vec3 black = mix(ink, rim_color, 1.0 - smoothstep(0.5, 0.86, around));
		black += eye_color * smoothstep(0.0, 0.5, eye);
		black = mix(black, eye_hot_color, smoothstep(0.55, 0.8, eye));
		color = mix(color, black, dark);
	}
	if (clean > 0.0) {
		// Si stacca a chiazze, dal basso, con l'orlo acceso; gli occhi si spengono per ultimi.
		float patch_ = corruption_fbm(UV2 * 6.0 + 3.0) * 0.6 + (1.0 - UV2.y) * 0.4;
		float line = clean * 1.12 - patch_;
		vec3 peeled = mix(color, mix(rim_color, texel.rgb, smoothstep(0.03, 0.1, line)), step(0.0, line));
		color = mix(peeled, mix(color, texel.rgb, smoothstep(0.82, 1.0, clean)), smoothstep(0.35, 0.5, eye));
	}
	// Nel patto: oltre lo strappo ha già i suoi colori.
	if (torn_free(SCREEN_UV)) {
		color = texel.rgb;
	}
	ALBEDO = color;
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
