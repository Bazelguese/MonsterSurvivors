shader_type spatial;
render_mode unshaded, cull_front;
// Il contorno del domatore: la stessa figura un poco più larga, vista da dentro.

uniform vec3 outline_color : source_color = vec3(0.0);
uniform float outline_pixels = 1.5;
// Di quanto sta più indietro della figura: così non buca i teli sottili (cappotto e fodera).
uniform float outline_behind = 0.07;

void vertex() {
	vec3 seen = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	seen *= 1.0 + outline_behind / max(length(seen), 0.001);
	vec4 clip = PROJECTION_MATRIX * vec4(seen, 1.0);
	vec2 way = (MODELVIEW_NORMAL_MATRIX * NORMAL).xy;
	way *= outline_pixels * 2.0 / max(length(way), 0.001);
	clip.xy += way / VIEWPORT_SIZE * clip.w;
	POSITION = clip;
}

void fragment() {
	ALBEDO = outline_color;
}
