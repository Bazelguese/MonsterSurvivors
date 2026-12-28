shader_type canvas_item;
// Una figura della prima schermata davanti al tramonto: in ombra è una sagoma rosso scura con un
// filo di controluce, in luce ha i suoi colori e un filo d'oro. lit va dall'una all'altra.

uniform float lit = 0.0;
// Da che parte sta il sole, e quanto è largo il filo, in parti dell'immagine.
uniform vec2 rim = vec2(0.012, -0.02);
uniform vec3 shade_dark : source_color = vec3(0.1, 0.022, 0.042);
uniform vec3 shade_light : source_color = vec3(0.3, 0.07, 0.085);
uniform vec3 rim_shade : source_color = vec3(0.93, 0.33, 0.135);
uniform vec3 rim_lit : source_color = vec3(1.0, 0.84, 0.45);

// Chi non si ha ancora: nero anche in luce, con un filo che ne fa leggere la forma e basta.
uniform float hidden = 0.0;
uniform vec3 hidden_color : source_color = vec3(0.0);
uniform vec3 hidden_rim : source_color = vec3(0.0);

// Gli occhi del boss restano accesi anche in ombra (0 = come tutto il resto).
uniform float embers = 0.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	vec2 toward = UV + rim;
	float beyond = texture(TEXTURE, toward).a;
	if (toward.x < 0.0 || toward.y < 0.0 || toward.x > 1.0 || toward.y > 1.0) {
		beyond = 0.0;
	}
	float edge = smoothstep(0.55, 0.25, beyond);
	vec3 color = own.a > 0.001 ? own.rgb : vec3(0.0);
	float bright = max(color.r, max(color.g, color.b));
	vec3 shade = mix(shade_dark, shade_light, bright * bright);
	color = mix(shade, color, lit);
	color = mix(color, mix(rim_shade, rim_lit, lit), edge * mix(0.95, 0.85, lit));
	color = mix(color, mix(hidden_color, hidden_rim, edge), hidden);
	color = mix(color, own.rgb, embers * smoothstep(0.3, 0.55, own.r - max(own.g, own.b)));
	COLOR = vec4(color, own.a) * tint;
}
