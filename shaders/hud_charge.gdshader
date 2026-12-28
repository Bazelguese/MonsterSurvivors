shader_type canvas_item;
// I musi della squadra quando l'All-Out è pronto: si caricano di luce. Una fascia netta li percorre uno dopo
// l'altro, e fra un passaggio e l'altro restano un po' dorati. lit = quanto (0 = disegni di sempre);
// flash = il lampo di quando si riempie. Le ombre e chi è a terra (colore scuro) non si accendono.

uniform float lit : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 light : source_color = vec4(1.0, 0.93, 0.55, 1.0);
uniform float grid = 3.0;
// La fascia: pixel al secondo, ogni quanti pixel ripassa, quanto è larga.
uniform float speed = 760.0;
uniform float span = 1150.0;
uniform float wide = 45.0;

varying vec2 at;
varying float is_lit;

void vertex() {
	at = VERTEX;
	is_lit = step(0.9, COLOR.r);
}

void fragment() {
	vec2 p = floor(at / grid) * grid;
	float behind = mod(TIME * speed - p.x - p.y * 0.5, span);
	float band = step(behind, wide) * 0.85;
	band = max(band, step(wide * 1.4, behind) * step(behind, wide * 1.75) * 0.6);
	// Il fondo respira a tre scatti.
	float breath = floor((sin(TIME * 5.0) * 0.5 + 0.5) * 2.99) / 2.0;
	// Luce che si somma ai colori, così il disegno si accende invece di velarsi; solo il lampo lo copre.
	float amount = max(band * 0.8, 0.14 + 0.14 * breath) * lit * is_lit;
	vec3 shone = COLOR.rgb + light.rgb * vec3(1.0, 0.82, 0.45) * amount;
	COLOR.rgb = mix(shone, light.rgb, flash * is_lit);
}
