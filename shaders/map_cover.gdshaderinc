// Se un punto di una figura è sepolto nel terreno della mappa (docs/PIANO_CANYON.md, passo K3b):
// lì non è coperto, è sotto, e non fa sagoma. I numeri li mette FigureSilhouette.make, dalla
// stessa tabella che usano i sistemi (MapShape.height_at).
// Il terreno nudo, senza rocce: rosso = byte alto, verde = byte basso, fra ground_range.x e
// ground_range.y. Due byte non si possono sfumare dalla scheda: si legge punto per punto.
uniform sampler2D ground_map : filter_nearest, repeat_disable;
uniform vec2 ground_range = vec2(0.0, 1.0);
// Da dove comincia la tabella (x, z), e il lato di una cella.
uniform vec2 table_origin = vec2(0.0);
uniform float table_cell = 1.0;

// Una quota della tabella, fra 0 e 1.
float table_point(sampler2D table, ivec2 at) {
	vec2 bytes = floor(texelFetch(table, at, 0).rg * 255.0 + 0.5);
	return (bytes.x * 256.0 + bytes.y) / 65535.0;
}

// La quota di una tabella in un punto (x, z), fra 0 e 1, mediata fra le quattro vicine; fuori
// dalla mappa vale il bordo più vicino.
float table_at(sampler2D table, vec2 p) {
	ivec2 last = textureSize(table, 0) - 1;
	vec2 at = clamp((p - table_origin) / table_cell, vec2(0.0), vec2(last));
	ivec2 from = ivec2(at);
	ivec2 to = min(from + 1, last);
	vec2 share = at - vec2(from);
	return mix(mix(table_point(table, from), table_point(table, ivec2(to.x, from.y)), share.x),
			mix(table_point(table, ivec2(from.x, to.y)), table_point(table, to), share.x), share.y);
}

// La quota del terreno, come MapShape.height_at. Non si chiama ground_at: è il nome di quella
// di shaders/terrain.gdshaderinc, e uno shader può includerli tutti e due.
float bare_ground_at(vec2 p) {
	return mix(ground_range.x, ground_range.y, table_at(ground_map, p));
}

// Vero se un punto sta sotto il terreno: è sepolto, non coperto.
bool is_buried(vec3 at) {
	return at.y < bare_ground_at(at.xz);
}

// La distanza da confrontare con ciò che è già disegnato (DEPTH): quella del punto `seen` (visto
// dalla camera) portato verso l'occhio, lungo la sua linea, a `nearer` del suo cammino. Sullo
// schermo il pixel resta lo stesso. In gl_compatibility le matrici la danno da -1 a 1.
float nearer_depth(vec3 seen, float nearer, mat4 projection) {
	vec4 at = projection * vec4(seen * nearer, 1.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return at.z / at.w * 0.5 + 0.5;
#else
	return at.z / at.w;
#endif
}
