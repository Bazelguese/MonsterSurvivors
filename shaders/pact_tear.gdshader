shader_type canvas_item;
render_mode unshaded;
// Il patto: lo strappo divide lo schermo. Di qua il mondo corrotto, a due toni viola (solo i rossi restano accesi), di
// là la luce. In mezzo la carta bianca col bordo nero, a pixel grossi.
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
// Quanto pesano le due tinte.
uniform float force = 1.0;
uniform vec2 heart = vec2(860.0, 430.0);
uniform vec3 paper : source_color = vec3(1.0, 0.98, 0.93);
uniform float clock = 0.0;
#include "res://shaders/torn.gdshaderinc"

const float DOTS[16] = { 0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0 };

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 full = SCREEN_UV * vec2(1920.0, 1080.0);
	vec2 px = floor(full / 3.0) * 3.0 + 1.5;
	float rip = torn_x(px.y);
	float down = torn_tip * 1200.0 - px.y;
	float open = step(0.0, down);
	bool is_free = open > 0.5 && px.x >= rip;
	// I due lembi si scostano.
	float off = (is_free ? -7.0 : 7.0) * open * force;
	vec3 c = texture(screen, SCREEN_UV + vec2(off / 1920.0, 0.0)).rgb;
	if (is_free) {
		c = mix(c, c * mix(1.7, 1.12, smoothstep(0.1, 0.6, luma(c))), force);
	} else {
		vec2 way = px - heart;
		float ray = fract(atan(way.y, way.x) / TAU * 9.0 + clock * 0.012);
		ivec2 cell = ivec2(full / 3.0) % 4;
		float grain = (DOTS[cell.y * 4 + cell.x] + 0.5) / 16.0;
		vec3 duo = mix(vec3(0.035, 0.012, 0.075), vec3(0.42, 0.22, 0.72), clamp(luma(c) * 1.5, 0.0, 1.0));
		duo += vec3(0.10, 0.045, 0.19) * step(grain, step(ray, 0.5) * smoothstep(200.0, 500.0, length(way)) * 0.75);
		float red = smoothstep(0.25, 0.5, c.r - max(c.g, c.b));
		c = mix(c, mix(duo, c, red), 0.82 * force * open);
	}
	float wide = 9.0 * clamp(down / 160.0, 0.0, 1.0);
	float from = abs(px.x - rip);
	if (open > 0.5 && from < wide + 5.0) {
		c = from < wide ? paper : vec3(0.02, 0.015, 0.03);
	}
	COLOR = vec4(c, 1.0);
}
