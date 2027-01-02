// La stella che cade nella brughiera: il masso acceso, che poi si raffredda (heat), e la sua coda (is_tail), un
// cono che si sfalda a quadretti verso la punta. Toni netti, niente sfumature.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform bool is_tail = false;
uniform float heat = 1.0;
uniform float clock = 0.0;
uniform vec3 white : source_color = vec3(1.0, 0.97, 0.84);
uniform vec3 gold : source_color = vec3(1.0, 0.72, 0.26);
uniform vec3 ember : source_color = vec3(0.86, 0.24, 0.08);
uniform vec3 stone : source_color = vec3(0.16, 0.13, 0.13);
uniform vec3 stone_lit : source_color = vec3(0.34, 0.29, 0.27);
uniform float shine = 1.5;

varying vec3 local;
varying vec3 facing;

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float h31(vec3 p) {
	return h21(p.xy + p.z * 17.3);
}

void vertex() {
	local = VERTEX;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (is_tail) {
		// Da 0 (al masso) a 1 (in punta).
		float along = 1.0 - UV.y * 2.0;
		along = clamp(along, 0.0, 1.0);
		vec2 cell = floor(vec2(UV.x * 18.0, along * 26.0 + clock * 30.0));
		float torn = h21(cell);
		if (torn < along * 1.15 - 0.12) {
			discard;
		}
		float hot = 1.0 - along + (torn - 0.5) * 0.35;
		ALBEDO = (hot > 0.72 ? white : hot > 0.38 ? gold : ember) * shine;
	} else {
		// Le crepe restano accese più a lungo della pietra.
		vec3 cell = floor(local * 9.0);
		float crack = h31(cell);
		float warm = heat * 1.25 - crack * 0.55;
		vec3 cold = dot(facing, normalize(vec3(-0.4, 0.8, 0.45))) > 0.35 ? stone_lit : stone;
		ALBEDO = warm > 0.72 ? white * shine : warm > 0.42 ? gold * shine : warm > 0.13 ? ember * 1.1 : cold;
	}
}
