shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Per le misure della vetrina (scripts/ui/map_view_report.gd): le rocce di un colore
// solo se stanno fra la camera e il punto guardato, nere se stanno oltre.

uniform vec4 near_color : source_color = vec4(0.0, 1.0, 1.0, 1.0);
// Quanto è lontano il punto guardato, lungo lo sguardo della camera (unità).
uniform float watched_depth = 0.0;

void fragment() {
	ALBEDO = -VERTEX.z < watched_depth ? near_color.rgb : vec3(0.0);
}
