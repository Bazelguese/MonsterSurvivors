// I fuochi fatui della brughiera: fiammelle azzurre sospese. Quelle a coppie della strada falsa da lontano sono
// fiammelle come le altre; da vicino si stringono e diventano occhi rossi. Quadretti rivolti a chi guarda, a
// pixel grossi. Di ogni copia (INSTANCE_CUSTOM): x il suo momento, y se è una coppia, z quanto è accesa.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float clock = 0.0;
uniform vec2 tamer = vec2(0.0);
// Da quanto vicino si vede che sono occhi: del tutto, e quando comincia.
uniform vec2 betray = vec2(10.0, 20.0);
uniform vec3 core : source_color = vec3(0.93, 1.0, 1.0);
uniform vec3 flame : source_color = vec3(0.30, 0.74, 1.0);
uniform vec3 edge : source_color = vec3(0.10, 0.34, 0.86);
uniform vec3 eye_core : source_color = vec3(1.0, 0.80, 0.62);
uniform vec3 eye : source_color = vec3(1.0, 0.13, 0.09);
// Quanto si vede oltre il bianco: il bagliore del filtro la raccoglie.
uniform float shine = 1.6;

varying flat vec3 mine;
varying flat float eyes;

const vec2 GRID = vec2(26.0, 20.0);

void vertex() {
	mine = INSTANCE_CUSTOM.xyz;
	vec3 at = MODEL_MATRIX[3].xyz;
	eyes = mine.y * (1.0 - smoothstep(betray.x, betray.y, distance(at.xz, tamer)));
	float bob = sin(clock * 1.9 + mine.x * 6.2832) * 0.14 * (1.0 - eyes);
	at.y += bob;
	float size = length(MODEL_MATRIX[0].xyz) * smoothstep(0.0, 0.25, mine.z);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * size, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * size, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * size, 0.0), vec4(at, 1.0));
}

// Una fiammella col centro in zero: dentro la sua sagoma scende da 1 a 0.
float burning(vec2 p, float when) {
	p.x += sin(p.y * 5.0 + when * 6.0) * 0.07 * smoothstep(-0.2, 0.5, p.y);
	float wide = mix(0.27, 0.02, smoothstep(-0.22, 0.52 + 0.05 * sin(when * 9.0), p.y));
	wide *= smoothstep(-0.40, -0.18, p.y);
	return 1.0 - abs(p.x) / max(wide, 0.001);
}

float staring(vec2 p, float side) {
	// Una mandorla che pende verso il centro.
	p.y -= side * p.x * 0.5;
	return 1.0 - length(p / vec2(0.21, 0.11));
}

void fragment() {
	vec2 cell = (floor(UV * GRID) + 0.5) / GRID;
	vec2 p = vec2((cell.x - 0.5) * 1.5, 0.55 - cell.y * 1.1);
	float when = clock + mine.x * 17.0;
	float lit = -1.0;
	if (mine.y > 0.5) {
		float apart = mix(0.42, 0.33, eyes);
		for (int k = 0; k < 2; k++) {
			float side = k == 0 ? -1.0 : 1.0;
			vec2 q = p - vec2(side * apart, 0.0);
			float blink = step(0.06, fract(when * 0.21));
			lit = max(lit, mix(burning(q / 0.82, when + side), staring(q, side) * blink - (1.0 - blink), step(0.5, eyes)));
		}
	} else {
		lit = burning(p, when);
	}
	if (lit <= 0.0) {
		discard;
	}
	vec3 cold = lit > 0.62 ? core : lit > 0.28 ? flame : edge;
	vec3 hot = lit > 0.5 ? eye_core : eye;
	ALBEDO = mix(cold, hot, step(0.5, eyes)) * shine;
}
