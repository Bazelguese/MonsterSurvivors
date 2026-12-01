shader_type spatial;
render_mode unshaded;
// Nemico segnaposto: un disco su un quad, con il bordo scuro.
// Il centro ha il colore del primo tipo (colore d'istanza del MultiMesh),
// la fascia attorno quello del secondo (dato extra d'istanza): per i nemici
// con un tipo solo i due colori sono uguali e la fascia non si nota.
// Il quarto numero del dato extra dice quali stati a tempo ha il nemico
// (somma di 1 rallentato, 2 stordito, 4 bagnato, divisa per 8):
// rallentato = bordo verde, stordito = punto giallo al centro,
// bagnato = anellino azzurro.

const vec3 SLOW_COLOR = vec3(0.35, 1.0, 0.3);
const vec3 STUN_COLOR = vec3(1.0, 0.95, 0.3);
const vec3 WET_COLOR = vec3(0.55, 0.95, 1.0);

varying vec4 ring_color;

void vertex() {
	ring_color = INSTANCE_CUSTOM;
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	if (d > 1.0) {
		discard;
	}
	int status = int(ring_color.a * 8.0 + 0.5);
	vec3 body = mix(COLOR.rgb, ring_color.rgb, step(0.5, d));
	vec3 border = (status & 1) != 0 ? SLOW_COLOR : body * 0.3;
	vec3 color = mix(body, border, step(0.8, d));
	if ((status & 4) != 0 && d > 0.28 && d < 0.4) {
		color = WET_COLOR;
	}
	if ((status & 2) != 0 && d < 0.2) {
		color = STUN_COLOR;
	}
	ALBEDO = color;
}
