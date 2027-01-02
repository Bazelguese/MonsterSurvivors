// Lo strappo del patto (PactFilm): sei punti dall'alto in basso su uno schermo di 1920 x 1080, e fin dove è già sceso.
// Di qua il mondo è ancora corrotto, di là è libero. Gli stessi punti a schermo, fondale, creatura e orda.
uniform vec2 torn[6];
uniform float torn_tip = 0.0;

// Dove passa a quell'altezza.
float torn_x(float y) {
	for (int k = 0; k < 5; k++) {
		if (y <= torn[k + 1].y) {
			return mix(torn[k].x, torn[k + 1].x, clamp((y - torn[k].y) / (torn[k + 1].y - torn[k].y), 0.0, 1.0));
		}
	}
	return torn[5].x;
}

// Questo punto dello schermo è dalla parte libera.
bool torn_free(vec2 screen_uv) {
	vec2 px = screen_uv * vec2(1920.0, 1080.0);
	return torn_tip > 0.0 && px.y < torn_tip * 1200.0 && px.x > torn_x(px.y);
}
