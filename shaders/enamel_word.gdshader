shader_type canvas_item;
render_mode unshaded;
// Le parole grandi dello smalto (scripts/ui/enamel_word.gd): orli a pixel grossi, e dove il colore è la chiave
// (magenta pieno) la lettera si riempie di bande nette, chiare in alto e scure in basso.

uniform vec3 tones[5] : source_color;
uniform float grid = 3.0;
uniform float tall = 100.0;

varying vec2 at;
varying vec4 ink;

void vertex() {
	at = VERTEX;
	ink = COLOR;
}

void fragment() {
	// Il quadretto in cui si cade: si legge la lettera nel suo centro.
	vec2 step_by = (floor(at / grid) + 0.5) * grid - at;
	mat2 inv = inverse(mat2(dFdx(at), dFdy(at)));
	vec2 on_screen = inv * step_by;
	float there = texture(TEXTURE, UV + dFdx(UV) * on_screen.x + dFdy(UV) * on_screen.y).a;
	if (there < 0.5) {
		discard;
	}
	vec3 color = ink.rgb;
	if (ink.r > 0.99 && ink.g < 0.01 && ink.b > 0.99) {
		vec2 cell = floor(at / grid);
		float dots = mod(cell.x + cell.y, 2.0) * 0.035;
		float up = -(cell.y * grid) / tall + dots;
		color = up > 0.50 ? mix(tones[4], vec3(1.0), 0.55) : up > 0.33 ? tones[4] : up > 0.13 ? tones[3] : tones[2];
	}
	COLOR = vec4(color, ink.a);
}
