shader_type spatial;
render_mode cull_disabled, specular_disabled;
// La carta del libro della mappa (tools/book_model.py): un colore per faccia, con la luce vera del
// piccolo mondo del libro. I colori valgono così come sono scritti, senza conversioni: tinta compresa. UV.x = brilla da solo, UV.y = non prende la tinta.
uniform vec4 tint = vec4(1.0, 1.0, 1.0, 0.0);
// Quanto è scura, e quanto brilla quello che brilla.
uniform float shade = 1.0;
uniform float glow = 1.0;
// Quanto è cresciuto ogni pezzo sul suo posto (le cose del quarto che cambia, guardate).
uniform float grow = 1.0;

void vertex() {
	VERTEX *= grow;
}

void fragment() {
	vec3 paper = mix(COLOR.rgb, COLOR.rgb * tint.rgb, tint.a * (1.0 - UV.y));
	ALBEDO = paper * shade * (1.0 - UV.x * 0.6);
	EMISSION = paper * UV.x * glow;
	ROUGHNESS = 1.0;
}
