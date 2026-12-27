shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// La luce della scena in cui il boss entra nella tana: una luna enorme dietro, nebbia bassa, figure
// scure e solo i rossi accesi. È un velo su tutto lo schermo: strength lo fa entrare e uscire.

uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
// Verso la luna; quanto è grande (in radianti; 0 = solo il chiarore).
uniform vec3 moon = vec3(0.0, 0.1, -1.0);
uniform float disc = 0.13;
uniform vec3 mist_dark : source_color = vec3(0.13, 0.155, 0.175);
uniform vec3 mist_light : source_color = vec3(0.56, 0.55, 0.50);
uniform vec3 disc_color : source_color = vec3(0.93, 0.89, 0.78);
// Da dove comincia la nebbia, quanto è fitta, quanta ce n'è a terra, quanto resta chiaro il resto.
uniform vec4 mist = vec4(9.0, 0.045, 0.55, 0.42);
uniform float ground_y = 0.0;
uniform float clock = 0.0;
uniform float strength = 0.0;

float rnd(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rnd(i), rnd(i + vec2(1.0, 0.0)), f.x), mix(rnd(i + vec2(0.0, 1.0)), rnd(i + vec2(1.0, 1.0)), f.x), f.y);
}

float clouds(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.3 + 7.0) * 0.3 + noise(p * 5.1) * 0.15;
}

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 0.0, 1.0);
}

void fragment() {
	float depth = texture(depth_map, SCREEN_UV).r;
	vec4 seen = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, depth) * 2.0 - 1.0, 1.0);
	vec3 at = (INV_VIEW_MATRIX * vec4(seen.xyz / seen.w, 1.0)).xyz;
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	float far = min(length(at - eye), 400.0);
	vec3 way = normalize(at - eye);
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float red = smoothstep(0.12, 0.5, c.r - max(c.g, c.b)) * step(c.g, c.r * 0.45);
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.72) * mix(mist.w, 1.0, red);
	float to_moon = max(dot(way, normalize(moon)), 0.0);
	float halo = pow(to_moon, 7.0) * 0.55 + pow(to_moon, 60.0) * 0.45;
	float roll = clouds(at.xz * 0.16 + vec2(clock * 0.09, clock * 0.03));
	float sky_roll = clouds(vec2(way.x * 5.0 + way.z * 3.7 + clock * 0.02, way.y * 11.0) + 40.0);
	vec3 air = mix(mist_dark, mist_light, clamp(halo * (0.75 + 0.5 * sky_roll), 0.0, 1.0));
	float thick = 1.0 - exp(-max(far - mist.x, 0.0) * mist.y);
	float height = clamp(1.0 - (at.y - ground_y) / 2.6, 0.0, 1.0);
	thick = max(thick, mist.z * height * smoothstep(mist.x * 0.35, mist.x * 1.6, far) * smoothstep(0.25, 0.75, roll + 0.12));
	bool sky = far > 120.0;
	if (sky) {
		thick = 1.0;
		float edge = acos(clamp(to_moon, 0.0, 1.0));
		float body = disc <= 0.0 ? 0.0 : 1.0 - smoothstep(disc * 0.97, disc * 1.03, edge);
		air = mix(air, disc_color * (0.72 + 0.35 * sky_roll), body);
	}
	vec3 color = mix(c, air, thick * (1.0 - red * (sky ? 0.0 : 0.75)));
	// Un filo di grana, se no il cielo si divide a strisce.
	color += (rnd(floor(FRAGCOORD.xy / 2.0)) - 0.5) * 0.012;
	ALBEDO = color;
	ALPHA = strength;
}
