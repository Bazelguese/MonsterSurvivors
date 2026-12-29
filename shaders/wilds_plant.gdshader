shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, world_vertex_coords;
#include "res://shaders/wilds.gdshaderinc"
#include "res://shaders/parted.gdshaderinc"
// Le piante: riquadri girati come la camera, gli stessi ripetuti su tutta la mappa. Che pianta è, e se c'è, lo
// decide la terra su cui cade. Dati di ognuna (INSTANCE_CUSTOM): sorte, grandezza, specchiata, tinta.
// Il foglio (tools/wilds_art.py): 0 ciuffo, 1 erba bassa, 2 ginestra, 3 margherite, 4 felce, 5 felce piccola,
// 6 campanule, 7 spighe; di notte nel Bosco anche 8 foglie larghe, 9 funghi, 10 digitale, 11 equiseto, 12 felce alta.
uniform sampler2D sheet : filter_linear_mipmap;
uniform vec3 cam_right = vec3(1, 0, 0);
uniform vec3 cam_up = vec3(0, 1, 0);
uniform vec2 walker = vec2(0.0);
uniform float reach = 110.0;
uniform float wind = 0.18;
uniform vec3 coast_low : source_color;
uniform vec3 coast_high : source_color;
uniform vec3 wood_low : source_color;
uniform vec3 wood_high : source_color;
uniform vec3 moor_low : source_color;
uniform vec3 moor_high : source_color;
uniform vec3 petal_a : source_color;
uniform vec3 petal_b : source_color;
uniform vec3 petal_c : source_color;
uniform vec3 bell : source_color;
uniform vec3 ink : source_color;
varying vec2 suv;
varying flat vec3 leaf_a;
varying flat vec3 leaf_b;
varying flat vec3 bud;
varying flat float sun;
// Quanto fanno luce i suoi fiori, o i cappelli dei funghi.
varying flat float shines;
uniform vec3 cap : source_color = vec3(0.6);
uniform vec3 foxglove : source_color = vec3(0.6);
// Il fuoco del quarto: quanto brucia, e quanto è nera.
varying flat vec2 burn;
varying vec3 wp;
varying float mist;

bool away_from_healed(vec2 p) { return healed(p) < 0.5; }

void vertex() {
	vec2 feet = MODEL_MATRIX[3].xz;
	float luck = INSTANCE_CUSTOM.x;
	float tint = INSTANCE_CUSTOM.w;
	float size = INSTANCE_CUSTOM.y;
	vec2 uv = map_uv(feet);
	vec3 g = textureLod(ground_map, uv, 0.0).rgb;
	vec3 where_ = textureLod(lands_map, uv, 0.0).rgb;
	vec3 light = textureLod(light_map, uv, 0.0).rgb;
	vec3 n = textureLod(normal_map, uv, 0.0).rgb * 2.0 - 1.0;
	float who = h21(floor(feet / 3.0) + 9.0) * 0.35 + luck * 0.65;
	bool woods = where_.r > where_.g && where_.r > 0.3;
	bool coast = where_.g >= where_.r && where_.g > 0.3;
	float thick = vnoise(feet * 0.075 + 40.0) * 1.7 - 0.12;
	float kind = 0.0;
	leaf_a = moor_low; leaf_b = moor_high; bud = petal_c;
	if (coast) {
		leaf_a = coast_low; leaf_b = coast_high;
		float bed = vnoise(feet * 0.11 + 17.0);
		float color = vnoise(feet * 0.07 + 60.0);
		bud = color < 0.42 ? petal_a : (color < 0.60 ? petal_b : petal_c);
		kind = who < 0.34 ? 0.0 : (who < 0.58 ? 1.0 : 3.0);
		if (bed > 0.52) { kind = who < 0.22 ? 0.0 : 3.0; thick += 0.45; }
		if (vnoise(feet * 0.05 + 90.0) > 0.66) { kind = who < 0.35 ? 1.0 : 2.0; bud = petal_a; }
	} else if (woods) {
		leaf_a = wood_low; leaf_b = wood_high;
		kind = who < 0.36 ? 4.0 : (who < 0.66 ? 5.0 : 1.0);
		bud = bell;
		if (vnoise(feet * 0.06 + 33.0) > 0.60) { kind = who < 0.2 ? 5.0 : 6.0; thick += 0.4; }
		if (enchanted > 0) {
			// Alte sotto le chiome e a macchie; dove si combatte basse e rade.
			vec2 group = patches(feet);
			float tall = max(smoothstep(0.56, 0.62, vnoise(feet * 0.05 + 12.0)), smoothstep(0.42, 0.52, light.b)) * smoothstep(5.5, 7.5, g.r * 16.0);
			bool high = tall > 0.3 + 0.4 * who;
			thick = high ? 0.72 : 0.30 + 0.45 * smoothstep(0.40, 0.65, group.y);
			kind = high ? (who < 0.55 ? 12.0 : (who < 0.8 ? 4.0 : 11.0)) : (group.x > 0.5 ? 6.0 : (who < 0.45 ? 5.0 : (who < 0.75 ? 1.0 : 8.0)));
			size *= high ? 1.0 : 0.82;
			if (group.x < 0.40 && fract(tint * 5.3) > 0.86) { kind = 10.0; bud = foxglove; }
			if (group.y > 0.66 && fract(tint * 3.1) > 0.62) { kind = 9.0; bud = cap; size *= high ? 0.5 : 0.7; thick += 0.5; }
		}
	} else {
		kind = who < 0.4 ? 0.0 : (who < 0.7 ? 1.0 : 7.0);
	}
	// Il quarto che cambia: nei fiori ovunque ginestre, nell'acqua meno piante.
	float other = woods && quarter_kind >= 0 && away_from_healed(feet) ? quarter_at(feet) : 0.0;
	burn = vec2(0.0);
	if (other > 0.5) {
		if (quarter_kind == 0) { kind = who < 0.3 ? 5.0 : 2.0; bud = quarter_glow * 1.3; thick += 0.35; }
		if (quarter_kind == 1) { vec3 fire = flames(feet); burn = fire.xz; size *= burn.x > 0.0 ? 1.3 + (0.35 * sin(clock * 9.0 + tint * 40.0) + 0.6) * burn.x : 1.0 - 0.5 * burn.y; }
		if (quarter_kind == 2 && fract(tint * 13.7) > 0.72) { size = 0.0; }
	}
	leaf_a = mix(leaf_a, quarter_leaf_low * quarter_gain, other * 0.85); leaf_b = mix(leaf_b, quarter_leaf_high * 1.3, other * 0.85);
	if (quarter_kind == 3) { bud = mix(bud, quarter_glow, other); }
	float road = g.r * 16.0;
	if (road < 4.6 + tint * 1.2 || g.g > 0.42 || n.y < 0.80 || fract(tint * 7.13) > thick) { size = 0.0; }
	float away = distance(feet, walker);
	size *= smoothstep(reach, reach * 0.72, away) * smoothstep(2.0, 4.5, distance(feet, CAMERA_POSITION_WORLD.xz));
	float ill = away < 90.0 ? sickness(feet, 5.0).x : 0.0;
	// L'arena di un ostacolo rotto: tornano alte, coi suoi colori.
	float fresh = away < 90.0 && arena_wave.z > 0.0 && away_from_healed(feet) ? changed(feet).x : 0.0;
	ill *= 1.0 - fresh;
	size *= 1.0 - 0.45 * ill;
	for (int i = 0; i < 9; i++) { if (distance(feet, pools[i].xy) < pools[i].z + 0.4) { size = 0.0; } }
	if (kind > 1.5 && kind < 2.5) { size *= 1.35; }
	if (kind > 3.5 && kind < 4.5) { size *= 1.15; }
	if (kind > 11.5) { size *= 1.6; }
	shines = kind == 9.0 || (kind == 6.0 && enchanted > 0) ? dream * (1.0 - ill) * step(other, 0.5) : 0.0;
	if (enchanted > 0) {
		// Attorno al domatore, e fra lui e chi guarda, stanno basse: si deve vedere chi combatte.
		vec2 eye = CAMERA_POSITION_WORLD.xz;
		vec2 to = walker - eye;
		float full = max(length(to), 0.1);
		to /= full;
		float along = dot(feet - eye, to);
		float aside = abs(dot(feet - eye, vec2(-to.y, to.x)));
		size *= mix(0.42, 1.0, smoothstep(3.0, 9.0, away) * smoothstep(1.5, 5.0, aside + max(along - full, 0.0)));
	}
	size *= parted_at(feet);
	vec2 q = vec2(UV.x - 0.5, 1.0 - UV.y);
	float wave = sin(clock * 2.1 - feet.x * 0.35 - feet.y * 0.2) * 0.7 + sin(clock * 4.3 + feet.x * 0.9) * 0.3;
	vec2 out_way = feet - walker;
	float push = smoothstep(1.8, 0.2, away);
	vec3 bend = cam_right * wave * wind * (woods ? 0.45 : 1.0) + vec3(out_way.x, 0.0, out_way.y) / max(away, 0.1) * push * 0.7;
	VERTEX = vec3(feet.x, ground_at(feet) - 0.04, feet.y) + (cam_right * q.x + cam_up * q.y * (1.0 - push * 0.35)) * size + bend * q.y * q.y * size;
	wp = VERTEX;
	mist = size > 0.0 ? mist_at(vec3(feet.x, VERTEX.y, feet.y), CAMERA_POSITION_WORLD) : 0.0;
	float u = INSTANCE_CUSTOM.z > 0.5 ? 1.0 - UV.x : UV.x;
	suv = (vec2(mod(kind, 4.0), floor(kind / 4.0)) + vec2(u, UV.y)) / 4.0;
	float under = light.b + (vnoise(feet * 0.75 + 3.0) - 0.5) * 0.75;
	sun = light.r * (1.0 - 0.92 * smoothstep(0.42, 0.50, under));
	// Sulla terra malata le piante sono secche e basse.
	leaf_a = mix(leaf_a, vec3(0.055, 0.045, 0.06), ill); leaf_b = mix(leaf_b, vec3(0.19, 0.16, 0.19), ill); bud = mix(bud, vec3(0.20, 0.08, 0.21), ill);
	leaf_a = mix(leaf_a, arena_dark * change_gain, fresh * 0.9); leaf_b = mix(leaf_b, arena_light * change_gain, fresh * 0.9); bud = mix(bud, arena_glow, fresh);
	leaf_a *= 0.85 + 0.3 * tint; leaf_b *= 0.85 + 0.3 * tint;
}

void fragment() {
	vec4 s = texture(sheet, suv);
	vec3 c = mix(leaf_a, leaf_b, clamp((s.r - 0.4) / 0.6, 0.0, 1.0));
	c = mix(c, bud * (0.55 + 0.5 * s.r), step(0.5, s.g));
	c = mix(c, vec3(0.1, 0.085, 0.08) * (0.6 + 0.9 * s.r), burn.y * 0.9);
	if (burn.x > 0.0) {
		// La pianta che brucia è una fiamma: chiara in basso, rossa in punta.
		float up = 1.0 - fract(suv.y * 4.0) + (vnoise(vec2(suv.x * 60.0, suv.y * 40.0 + clock * 5.0)) - 0.5) * 0.35;
		c = mix(vec3(1.0, 0.88, 0.42), quarter_glow, smoothstep(0.08, 0.2, up));
		c = mix(c, vec3(0.8, 0.16, 0.04), smoothstep(0.34, 0.46, up));
	}
	c = mix(burn.x > 0.0 ? vec3(0.42, 0.06, 0.02) : ink, c, smoothstep(0.15, 0.32, s.r));
	c = burn.x > 0.0 ? c * 1.1 : mix(lit_by(c, sun), c * 1.15, shines * step(0.5, s.g) * step(0.3, s.r));
	ALBEDO = aired_in(c, wp, CAMERA_POSITION_WORLD, mist);
	ALPHA = s.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
