shader_type spatial;
render_mode unshaded, cull_back;
// La Bardatura, la bestia da sella: i finimenti prendono luce come il domatore (tamer_model), lo spirito è luce,
// coi colori dell'elemento. Nel tessuto l'alfa dice cos'è: 1 = ferro, metà = luce (rosso = quanto è
// chiara, verde = dove sta lungo la corrente, blu = un po' di caso), 0,69 = luce che in punta si sfalda a quadretti
// (verde = quanto è lontana dalla radice), un quarto = gli occhi della testiera.
// Numeri: data/config/bard_model.tres e i segni in data/bard/.

uniform sampler2D cloth : source_color, filter_nearest_mipmap;
// Lo stesso tessuto letto com'è, per la luce: lì sono numeri, non colori.
uniform sampler2D told_cloth : filter_nearest_mipmap;
uniform vec3 light_from = vec3(-0.45, 0.75, 0.5);
uniform vec3 tone_dark : source_color = vec3(1.0);
uniform vec3 tone_middle : source_color = vec3(1.0);
uniform vec3 tone_light : source_color = vec3(1.0);
uniform float step_low = 0.4;
uniform float step_high = 0.7;
uniform float step_soft = 0.02;
uniform vec3 rim_color : source_color = vec3(1.0);
uniform float rim_strength = 0.0;
uniform float rim_from = 0.7;
uniform vec3 rim_direction = vec3(0.5, 0.8, -0.2);
// La luce, dal buio al chiaro.
uniform vec3 glow_scale[5] : source_color;
// Da che punto si sfalda, e quanto sono grandi i quadretti (in punti del tessuto).
uniform float fray_from = 0.4;
uniform float fray_cell = 3.0;
// Il tempo del gioco, mai TIME: così in Focus rallenta.
uniform float clock = 0.0;
uniform float flow_speed = 0.5;
uniform float flow_waves = 3.0;
uniform float flow_strength = 0.2;
uniform float glow_rim = 0.2;
// Quanto è più accesa del solito (il respiro, lo slancio).
uniform float lift = 0.0;
// I finimenti: quanto è acceso chi c'è dentro. A zero, vuoti, crepe e occhi sono fori bui.
uniform float kindled = 1.0;
// Quanto si vede attraverso (0-1), a quadretti: nel Focus si guarda il mostro, non lei.
uniform float faded = 0.0;
// La luce entra dal petto (heart, nel modello): c'è fin qui, e dove sta arrivando è più chiara.
uniform vec3 heart = vec3(0.0, 1.35, 0.2);
uniform float reach = 9.0;
// Il ferro: dove la luce non arriva resta buio; lo spirito lì non c'è ancora.
uniform bool filled = false;
varying vec3 place;
const vec3 HOLLOW = vec3(0.0021, 0.0024, 0.0030);

vec3 glow_at(float x) {
	float at = clamp(x, 0.0, 1.0) * 4.0;
	// A gradini, come il resto del tessuto.
	at = floor(at * 3.0 + 0.5) / 3.0;
	int k = min(int(at), 3);
	return mix(glow_scale[k], glow_scale[k + 1], at - float(k));
}

// La scacchiera 4x4 dei retini: ogni punto dello schermo ha la sua soglia.
float sieve(vec2 at) {
	ivec2 p = ivec2(at) % 4;
	int low = (p.x & 1) ^ (p.y & 1);
	int high = ((p.x >> 1) & 1) ^ ((p.y >> 1) & 1);
	return (float(low * 8 + (p.y & 1) * 4 + high * 2 + ((p.y >> 1) & 1)) + 0.5) / 16.0;
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	if (faded > 0.0 && sieve(FRAGCOORD.xy) < faded) {
		discard;
	}
	float beyond = distance(place, heart) - reach;
	float here = 1.0 - smoothstep(-0.12, 0.06, beyond);
	float front = reach > 8.0 ? 0.0 : smoothstep(-0.55, -0.05, beyond) * 0.55;
	vec3 n = normalize(NORMAL);
	vec4 paint = texture(cloth, UV);
	float edge = 1.0 - min(abs(dot(n, normalize(VIEW))), 1.0);
	if (paint.a > 0.75) {
		float lit = dot(n, normalize(light_from)) * 0.5 + 0.5;
		vec3 tone = mix(tone_dark, tone_middle, smoothstep(step_low - step_soft, step_low + step_soft, lit));
		tone = mix(tone, tone_light, smoothstep(step_high - step_soft, step_high + step_soft, lit));
		float from_above = clamp(dot(n, normalize(rim_direction)) * 1.6, 0.0, 1.0);
		ALBEDO = paint.rgb * tone + rim_color * smoothstep(rim_from, 1.0, edge) * from_above * rim_strength * (0.3 + paint.rgb * 1.4);
	} else if (paint.a > 0.37) {
		if (!(filled) && sieve(FRAGCOORD.xy) >= here) {
			discard;
		}
		vec3 told = texture(told_cloth, UV).rgb;
		if (paint.a > 0.6) {
			vec2 cell = floor(UV * vec2(textureSize(told_cloth, 0)) / fray_cell);
			float chance = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
			float gone = (told.g - fray_from) / (1.0 - fray_from) * 0.95 + 0.10 * sin(clock * flow_speed * 5.0 + chance * TAU);
			if (chance < gone) {
				discard;
			}
		}
		float wave = sin((told.g * flow_waves + told.b * 0.5 + clock * flow_speed) * TAU);
		float x = told.r + lift + front + flow_strength * wave * wave * wave + glow_rim * (edge * edge - 0.25);
		ALBEDO = mix(HOLLOW, glow_at(x), filled ? kindled * here : 1.0);
	} else {
		ALBEDO = mix(HOLLOW, glow_scale[4], kindled * here);
	}
}
