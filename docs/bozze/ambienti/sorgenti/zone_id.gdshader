shader_type spatial;
render_mode unshaded, fog_disabled;
// La mappa delle regioni: un colore piatto per regione, che la tavola rilegge (tre livelli per canale).
varying flat vec3 id;
void vertex() { id = COLOR.rgb; float n = floor(COLOR.g * 32.0 + 0.5); id = vec3(mod(n, 3.0), mod(floor(n / 3.0), 3.0), floor(n / 9.0)) * 0.5; }
void fragment() { ALBEDO = id; }
