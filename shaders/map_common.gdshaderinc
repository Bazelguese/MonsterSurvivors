// Quello che gli shader della mappa hanno in comune: il caso, le righe nette, le
// immagini della mappa, i sassi, la foschia. Nessun uniform: solo funzioni.

// Un numero a caso fra 0 e 1 per ogni numero, e per ogni casella. Senza seni:
// così esce lo stesso disegno su ogni scheda video.
float hash(float n) {
	n = fract(n * 0.1031);
	n *= n + 33.33;
	n *= n + n;
	return fract(n);
}

float hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Rumore morbido fra 0 e 1.
float soft_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(cell), hash2(cell + vec2(1.0, 0.0)), f.x),
			mix(hash2(cell + vec2(0.0, 1.0)), hash2(cell + vec2(1.0, 1.0)), f.x), f.y);
}

// Il sasso di una casella larga `cell`: dove sta il centro (x, y), quanto è grande
// (z, al più circa `size`) e se c'è (w: 1 se il caso sta sotto `share`).
vec4 stone_at(vec2 square, float cell, float share, float size) {
	vec2 at = 0.25 + 0.5 * vec2(hash2(square + 3.1), hash2(square + 7.7));
	return vec4((square + at) * cell, size * mix(0.5, 1.3, hash2(square + 11.3)),
			step(hash2(square + 17.9), share));
}

// Un gradino netto in `edge`, largo un pixel (così non fa scalette).
float cut(float edge, float value) {
	return clamp((value - edge) / max(fwidth(value), 1e-6) + 0.5, 0.0, 1.0);
}

// Quanto un pixel è coperto da una riga larga `width` pixel, a `gap` pixel dal
// suo centro. Una riga più sottile di un pixel sbiadisce invece di sfarfallare.
float ink(float gap, float width) {
	return clamp(width * 0.5 - gap + 0.5, 0.0, 1.0) * min(width, 1.0);
}

// Un'immagine della mappa letta con una curva morbida fra i punti (16 punti
// invece di 4): i confini tagliati a metà vengono lisci, senza spigoli.
// `spot` va da 0 a 1 sul terreno: gli estremi cadono sul centro dei punti ai bordi.
vec4 smooth_sample(sampler2D map, vec2 spot) {
	vec2 size = vec2(textureSize(map, 0));
	spot *= size - 1.0;
	vec2 base = floor(spot);
	vec2 f = spot - base;
	vec2 f2 = f * f;
	vec2 f3 = f2 * f;
	vec2 w0 = (1.0 - 3.0 * f + 3.0 * f2 - f3) / 6.0;
	vec2 w1 = (4.0 - 6.0 * f2 + 3.0 * f3) / 6.0;
	vec2 w3 = f3 / 6.0;
	vec2 low = w0 + w1;
	vec2 high = 1.0 - low;
	vec2 a = (base - 0.5 + w1 / low) / size;
	vec2 b = (base + 1.5 + w3 / high) / size;
	return texture(map, a) * low.x * low.y + texture(map, vec2(b.x, a.y)) * high.x * low.y
			+ texture(map, vec2(a.x, b.y)) * low.x * high.y + texture(map, b) * high.x * high.y;
}

// Quanto si vede attraverso la foschia (1 = tutto): in lontananza (`away` dalla
// camera, da `start` in poi) e nel fondo (`height` sotto `top`).
float fog_clear(float density, float away, float start, float height, float top, float depth_gain) {
	return exp(-density * (max(away - start, 0.0) + max(top - height, 0.0) * depth_gain));
}
