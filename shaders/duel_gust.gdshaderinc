// La voce del boss che passa sulla radura (DuelScenery.gust): chi è sulla sua strada si corica quando
// arriva l'onda, e poi oscilla finché si raddrizza. L'orologio è quello della radura.
const int GUSTS = 4;
// Da dove parte (x, z), a che ora, quanto corre al secondo; verso (x, z), forza, fin dove arriva.
uniform vec4 gust_from[4];
uniform vec4 gust_way[4];

// Di quanto e verso dove si piega chi sta in root (x, z del mondo), all'ora now.
vec2 gusted(vec2 root, float now) {
	vec2 push = vec2(0.0);
	for (int i = 0; i < GUSTS; i++) {
		if (gust_way[i].z <= 0.0) {
			continue;
		}
		vec2 away = root - gust_from[i].xy;
		float far = dot(away, gust_way[i].xy);
		float aside = length(away - gust_way[i].xy * far);
		float since = now - gust_from[i].z - far / gust_from[i].w;
		float reach = smoothstep(gust_way[i].w + 1.5, gust_way[i].w, far) * smoothstep(1.4 + far * 0.55, 0.4 + far * 0.25, aside) * step(-0.5, far);
		if (since > 0.0) {
			push += gust_way[i].xy * gust_way[i].z * reach * smoothstep(0.0, 0.05, since) * exp(-since * 3.2) * (0.55 + 0.45 * cos(since * 15.0));
		}
	}
	return push;
}
