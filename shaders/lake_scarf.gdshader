shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Una sciarpa del lago delle domande: un nastro col suo spessore lungo una linea che le dà LakeScarf,
// appeso al ramo, in volo o attorno al collo. Stessi quadretti e stessi toni di quella che il domatore ha
// addosso, così quando è al suo posto si passa dall'una all'altra senza accorgersene.

const int POINTS = 56;
// La linea di mezzo, da dove è appesa alla punta: posto e metà larghezza.
uniform vec4 spine[POINTS];
// Da che parte è larga, e metà spessore.
uniform vec4 across[POINTS];
uniform vec3 shades[4];
uniform float len = 1.75;
uniform float seed = 0.0;
// Quanto è accesa appesa al ramo; e quanto prende invece la luce del domatore (0-1).
uniform float lit = 1.0;
uniform float worn = 0.0;
// Quanta se n'è andata, a quadretti (0-1): sotto c'è già quella vera.
uniform float gone = 0.0;
uniform float dim = 1.0;
uniform vec3 light_from = vec3(-0.6, 0.8, 0.25);
uniform vec3 moon_direction = vec3(-0.09, 0.4, -1.0);
uniform vec3 rim_color : source_color = vec3(0.66, 0.74, 0.80);
uniform float rim_strength = 1.6;

const float WEAVE = 86.0;
const vec3 TONE_DARK = vec3(0.24, 0.29, 0.38);
const vec3 TONE_MIDDLE = vec3(0.42, 0.48, 0.58);
const vec3 TONE_LIGHT = vec3(0.80, 0.86, 0.94);

varying vec3 facing;
varying float half_wide;
// Quanto la stoffa è raccolta (0 = aperta come un nastro, 1 = arrotolata attorno al collo).
varying float bunched;

// Le pieghe della stoffa raccolta: corrono per il lungo, si aprono e si richiudono (0 = in fondo, 1 = in cima).
float pleat(vec2 at) {
	float bend = sin(at.x * 7.0 + seed) * 0.9 + sin(at.x * 17.0 + seed * 2.0) * 0.5;
	float big = abs(sin(at.y * 9.42478 + bend));
	float small = abs(sin(at.y * 15.70796 - bend * 1.4 + 1.0));
	return big * 0.7 + small * 0.3;
}

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453);
}

float cloud(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(dice(i), dice(i + vec2(1.0, 0.0)), f.x), mix(dice(i + vec2(0.0, 1.0)), dice(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec4 along(vec4 a, vec4 b, vec4 c, vec4 d, float t) {
	return 0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t);
}

void vertex() {
	// VERTEX.x = a che punto della lunghezza (0-1), VERTEX.yz = il punto del giro.
	float place = VERTEX.x * float(POINTS - 1);
	int k = min(int(place), POINTS - 2);
	float t = place - float(k);
	int before = max(k - 1, 0);
	int after = min(k + 2, POINTS - 1);
	vec4 middle = along(spine[before], spine[k], spine[k + 1], spine[after], t);
	vec4 wide = mix(across[k], across[k + 1], t);
	vec3 way = normalize(along(spine[before], spine[k], spine[k + 1], spine[after], min(t + 0.05, 1.05)).xyz - along(spine[before], spine[k], spine[k + 1], spine[after], t - 0.05).xyz);
	vec3 side = normalize(wide.xyz - way * dot(way, wide.xyz));
	vec3 out_of = cross(side, way);
	half_wide = middle.w;
	bunched = smoothstep(0.12, 0.42, wide.w / max(middle.w, 0.001));
	VERTEX.yz *= 1.0 + bunched * (pleat(vec2(VERTEX.x * len, UV.y)) - 0.62) * 0.42;
	NORMAL = normalize(side * VERTEX.y / max(middle.w, 0.001) + out_of * VERTEX.z / max(wide.w, 0.001));
	facing = NORMAL;
	VERTEX = middle.xyz + side * VERTEX.y * middle.w + out_of * VERTEX.z * wide.w;
}

void fragment() {
	// UV.x lungo la stoffa, UV.y attorno: i quadretti stanno fermi sulla stoffa.
	vec2 spot = vec2(UV.x * len, UV.y * 0.6);
	vec2 px = floor(spot * WEAVE) / WEAVE;
	float left = len - spot.x;
	float thread = dice(vec2(floor(UV.y * 52.0), 3.0));
	if (left < 0.02 + 0.10 * thread * thread || dice(floor(spot * WEAVE) + 7.0) < gone) {
		discard;
	}
	vec3 n = normalize(NORMAL);
	// Addosso a lui la stoffa è dipinta, come nel suo modello: conta poco da che parte guarda.
	float fall = dot(normalize(facing), normalize(mix(vec3(-0.35, 0.75, 0.6), vec3(-0.15, 1.0, -0.1), worn)));
	float light = mix(0.30, 0.47, worn) + fall * mix(0.45, 0.26, worn) + (cloud(px * vec2(5.0, 16.0)) - 0.5) * 0.62 + (cloud(px * 34.0) - 0.5) * 0.20;
	light += (mod(floor(spot.x * WEAVE) + floor(spot.y * WEAVE), 2.0) - 0.5) * 0.12;
	// In fondo alle pieghe è scura, in cima prende luce.
	float ridge = pleat(vec2(px.x, px.y / 0.6));
	light += bunched * (smoothstep(0.10, 0.85, ridge) - 0.62) * 0.55;
	vec3 color = light < 0.16 ? shades[0] : light < 0.40 ? shades[1] : light < 0.70 ? shades[2] : shades[3];
	float bands = step(0.15, left) * step(left, 0.175) + step(0.105, left) * step(left, 0.12);
	color = mix(color, shades[0] * 0.6, bands * 0.8);
	float turned = dot(n, normalize(light_from)) * 0.5 + 0.5;
	vec3 tone = mix(TONE_DARK, TONE_MIDDLE, smoothstep(0.26, 0.58, turned));
	tone = mix(tone, TONE_LIGHT, smoothstep(0.56, 0.88, turned));
	float moonlit = clamp(dot(n, normalize((VIEW_MATRIX * vec4(moon_direction, 0.0)).xyz)) * 1.4, 0.0, 1.0);
	float edge = 1.0 - abs(dot(n, normalize(VIEW)));
	vec3 rim = rim_color * rim_strength * moonlit * smoothstep(0.2, 1.0, edge) * (0.3 + color * 1.4);
	ALBEDO = mix(color * lit, (color * tone + rim) * dim, worn);
}
