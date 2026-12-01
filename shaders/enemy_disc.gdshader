shader_type spatial;
render_mode unshaded;
// Nemico segnaposto. Due modi, scelti dall'alfa del colore d'istanza:
// - alfa 1: un disco su un quad, con il bordo scuro. Il centro ha il colore del
//   primo tipo (colore d'istanza del MultiMesh), la fascia attorno quello del
//   secondo (dato extra d'istanza);
// - alfa minore di 1: uno sprite della pila "sprites" (l'alfa dice quale).
//   Il colore d'istanza è una tinta grigia di partenza (0,5): più scuro vuol dire
//   "a terra", più chiaro vuol dire "evidenziato in mira". Il primo numero del
//   dato extra (che per i dischi è il rosso della fascia) dice se specchiarlo.
// Il quarto numero del dato extra dice quali stati a tempo ha il nemico
// (somma di 1 rallentato, 2 stordito, 4 bagnato, divisa per 8).
// Disco: rallentato = bordo verde, stordito = punto giallo al centro,
// bagnato = anellino azzurro. Sprite: una velatura dello stesso colore.

const vec3 SLOW_COLOR = vec3(0.35, 1.0, 0.3);
const vec3 STUN_COLOR = vec3(1.0, 0.95, 0.3);
const vec3 WET_COLOR = vec3(0.55, 0.95, 1.0);
const float SPRITE_TINT = 0.5;
const float SPRITE_LAYERS_SCALE = 32.0;
const float STATUS_VEIL = 0.35;

uniform sampler2DArray sprites : source_color, filter_nearest;

varying vec4 ring_color;

void vertex() {
	ring_color = INSTANCE_CUSTOM;
}

void fragment() {
	int status = int(ring_color.a * 8.0 + 0.5);
	if (COLOR.a < 0.99) {
		float layer = floor(COLOR.a * SPRITE_LAYERS_SCALE + 0.5) - 1.0;
		float u = ring_color.r > 0.5 ? 1.0 - UV.x : UV.x;
		vec4 texel = texture(sprites, vec3(u, UV.y, layer));
		if (texel.a < 0.5) {
			discard;
		}
		float light = COLOR.r / SPRITE_TINT;
		vec3 color = light > 1.0 ? mix(texel.rgb, vec3(1.0), light - 1.0) : texel.rgb * light;
		if ((status & 1) != 0) {
			color = mix(color, SLOW_COLOR, STATUS_VEIL);
		}
		if ((status & 4) != 0) {
			color = mix(color, WET_COLOR, STATUS_VEIL);
		}
		if ((status & 2) != 0) {
			color = mix(color, STUN_COLOR, STATUS_VEIL);
		}
		ALBEDO = color;
	} else {
		float d = length(UV * 2.0 - 1.0);
		if (d > 1.0) {
			discard;
		}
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
}
