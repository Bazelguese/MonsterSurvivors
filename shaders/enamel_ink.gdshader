shader_type canvas_item;
render_mode unshaded;
// Una scritta sopra un pezzo di smalto che si riempie: scura sulla parte piena, chiara sul resto.
// "edge" è un punto del confine, "across" la direzione perpendicolare, verso la parte vuota.

uniform vec2 edge;
uniform vec2 across = vec2(1.0, 0.0);
uniform vec4 dark : source_color = vec4(0.07, 0.04, 0.01, 1.0);
// Vero per l'ombra: si vede solo sulla parte vuota.
uniform bool only_empty = false;

varying vec2 at;

void vertex() {
	// Le lettere si disegnano girate: serve il posto sul foglio, non quello nella scritta.
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	bool full = dot(at - edge, across) < 0.0;
	if (full) {
		COLOR.rgb = dark.rgb;
		COLOR.a *= only_empty ? 0.0 : 1.0;
	}
}
