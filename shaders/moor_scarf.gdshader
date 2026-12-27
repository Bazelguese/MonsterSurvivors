shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Il lembo di sciarpa che esce dalla terra al centro della tana, mosso dal vento. Un nastro: UV.y va
// dalla terra (0) alla frangia (1), UV.x da un bordo all'altro. gone = quanto la terra se l'è mangiata.

uniform float tall = 1.35;
uniform float wide = 0.13;
uniform float clock = 0.0;
uniform float gone = 0.0;
uniform float ground_drop = 0.06;

const vec3 SHADE_LOW = vec3(0.012, 0.005, 0.001);
const vec3 SHADE_MID = vec3(0.21, 0.078, 0.006);
const vec3 SHADE_HIGH = vec3(0.55, 0.27, 0.035);
const int STEPS = 16;

varying float lit;

// Il filo in mezzo al nastro, a l unità dalla terra: sale dritto e poi il vento lo piega.
vec3 spine(float l, out vec3 along) {
	vec3 p = vec3(0.0, -ground_drop, 0.0);
	along = vec3(0.0, 1.0, 0.0);
	float d = l / float(STEPS);
	for (int k = 0; k < STEPS; k++) {
		float s = (float(k) + 0.5) * d / tall;
		float lean = 0.12 + 1.35 * smoothstep(0.1, 0.95, s) + sin(s * 7.0 - clock * 5.2) * 0.42 * s + sin(clock * 1.3) * 0.16 * s;
		float side = sin(s * 5.0 - clock * 3.7 + 1.0) * 0.5 * s;
		along = normalize(vec3(sin(lean), cos(lean), side));
		p += along * d;
	}
	return p;
}

void vertex() {
	float t = UV.y;
	// Tirata giù: ogni punto scorre verso la terra.
	float l = max(t - gone, 0.0) * tall;
	vec3 along;
	vec3 mid = spine(l, along);
	float twist = 0.5 + sin(t * 6.0 - clock * 2.6) * 0.75 * t;
	vec3 across = normalize(cross(along, vec3(0.0, 0.0, 1.0)));
	vec3 depth = normalize(cross(across, along));
	vec3 flat_way = across * cos(twist) + depth * sin(twist);
	vec3 out_way = normalize(cross(flat_way, along));
	float u = UV.x * 2.0 - 1.0;
	// Alla base è raccolta; in su si apre, con due pieghe.
	float opened = mix(0.42, 1.0, smoothstep(0.0, 0.4, t));
	float fold = sin(u * 4.6 + t * 4.0 - clock * 1.5);
	VERTEX = mid + flat_way * u * wide * opened + out_way * fold * 0.028 * (1.25 - 0.6 * t);
	lit = 0.42 + 0.34 * abs(cos(twist)) + 0.26 * fold - 0.25 * smoothstep(0.25, 0.0, t);
	lit *= step(gone, t);
}

void fragment() {
	// Frangia sfilacciata in cima.
	float strand = fract(UV.x * 9.0);
	float cut = 0.93 + 0.06 * sin(floor(UV.x * 9.0) * 2.4);
	if (UV.y > 0.9 && (strand < 0.3 || UV.y > cut)) {
		discard;
	}
	float weave = 0.05 * sin(UV.y * 260.0) + 0.04 * sin(UV.x * 70.0);
	float l = clamp(lit + weave, 0.0, 1.0);
	// Toni netti, come la sua.
	l = floor(l * 6.0 + 0.5) / 6.0;
	vec3 color = l < 0.5 ? mix(SHADE_LOW, SHADE_MID, l * 2.0) : mix(SHADE_MID, SHADE_HIGH, l * 2.0 - 1.0);
	float band = step(0.78, UV.y) * step(UV.y, 0.81) + step(0.84, UV.y) * step(UV.y, 0.86);
	color *= mix(1.0, 0.35, clamp(band, 0.0, 1.0));
	ALBEDO = color;
}
