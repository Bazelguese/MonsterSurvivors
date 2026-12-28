// La terra che cambia durante la partita: l'arena di un ostacolo rotto e il quarto con la sua regola. In comune
// fra brughiera (moor.gdshaderinc) e Bosco (wilds.gdshaderinc), che prima devono avere clock, h21 e vnoise.
// L'arena cambiata più vicina (un ostacolo rotto): centro, mezza lunghezza e mezza larghezza;
// quanto è girata; da dove parte l'onda e fin dove è arrivata; i colori della terra nuova.
uniform vec4 arena_shape = vec4(0.0, 0.0, 1.0, 1.0);
uniform float arena_turn = 0.0;
uniform vec3 arena_wave = vec3(0.0);
uniform vec3 arena_dark : source_color;
uniform vec3 arena_light : source_color;
uniform vec3 arena_glow : source_color;
// Quanto qui la terra è cambiata (0-1), e la cresta dell'onda.
vec2 changed(vec2 p) {
	if (arena_wave.z <= 0.0) { return vec2(0.0); }
	vec2 q = p - arena_shape.xy;
	q = vec2(q.x * cos(arena_turn) + q.y * sin(arena_turn), q.y * cos(arena_turn) - q.x * sin(arena_turn));
	float ragged = (vnoise(p * 0.8) - 0.5) * 2.4;
	float edge = (length(q / arena_shape.zw) - 1.0) * min(arena_shape.z, arena_shape.w) + ragged + 0.6;
	float d = distance(p, arena_wave.xy) + ragged - arena_wave.z;
	float inside = smoothstep(0.5, -0.5, edge);
	return vec2(inside * smoothstep(0.8, -0.8, d), inside * smoothstep(1.4, 0.0, abs(d)));
}
// Il quarto che cambia (ZonesQuarterData): la regola (0 fiori, 1 fuoco, 2 acqua, 3 infestato, sotto
// zero nessuno), il suo rettangolo (x, z da; x, z a) e i colori di terra, erba e foglie.
uniform int quarter_kind = -1;
uniform vec4 quarter_area = vec4(0.0);
uniform vec3 quarter_soil : source_color;
uniform vec3 quarter_low : source_color;
uniform vec3 quarter_high : source_color;
uniform vec3 quarter_glow : source_color;
uniform vec3 quarter_leaf_low : source_color;
uniform vec3 quarter_leaf_high : source_color;
// Il fuoco: verso (x, z), da dove si conta la strada, quanto è lunga; fin dove è arrivata ogni riga;
// quanto sono spesse, e il numero a caso dei varchi. Gli stessi conti di ZonesFire.
uniform vec4 fire_road = vec4(1.0, 0.0, 0.0, 1.0);
uniform vec3 fire_lines = vec3(-1000.0);
uniform vec2 fire_look = vec2(4.0, 0.0);
float quarter_depth(vec2 p) {
	return min(min(p.x - quarter_area.x, quarter_area.z - p.x), min(p.y - quarter_area.y, quarter_area.w - p.y));
}
// Quanto qui è il quarto che cambia (0-1): il bordo è a macchie.
float quarter_at(vec2 p) {
	if (quarter_kind < 0) { return 0.0; }
	float d = quarter_depth(p);
	if (d < -9.0) { return 0.0; }
	return smoothstep(-0.8, 0.8, d + (vnoise(p * 0.16) - 0.5) * 9.0 + (vnoise(p * 0.8 + 5.0) - 0.5) * 3.0);
}
// Il fuoco qui, spesso deep: quanto brucia (1 sul fronte, meno dietro), quanto è vicino a chi l'aspetta, e
// quanto è nero dove è appena passato.
vec3 blaze(vec2 p, float deep) {
	vec3 most = vec3(0.0);
	if (quarter_kind != 1 || quarter_depth(p) < 3.0) { return most; }
	float u = dot(p, fire_road.xy) - fire_road.z;
	float s = dot(p, abs(fire_road.yx));
	for (int k = 0; k < 3; k++) {
		float n = float(k);
		float d = u - (fire_lines[k] + 5.0 * sin(s * 0.045 + fire_look.y + n * 2.0) + 1.5 * sin(s * 0.21 + fire_look.y * 3.0));
		float fuel = sin(s * 0.09 + fire_look.y + n * 2.1) + sin(s * 0.037 + fire_look.y * 1.7 + n * 4.0) + 0.55;
		if (fuel <= 0.0) { continue; }
		if (d <= 0.0 && d > -deep) { most.x = max(most.x, 1.0 + 0.55 * d / deep); }
		if (d > 0.0 && d < 4.0) { most.y = max(most.y, 1.0 - d / 4.0); }
		if (d <= -deep * 0.6) { most.z = max(most.z, smoothstep(-46.0, -14.0, d) * smoothstep(0.0, 0.25, fuel)); }
	}
	return most;
}
vec3 flames(vec2 p) { return blaze(p, fire_look.x); }
