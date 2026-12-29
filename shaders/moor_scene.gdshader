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
// Quanto è buio (restano i rossi e le luci qui sotto); il filo di luna sui bordi; una luce in più, da che
// parte arriva e di che colore; gli occhi del boss: quanto illuminano, da dove e fin dove.
uniform float dark = 0.0;
uniform float rim = 0.0;
uniform vec3 key_way = vec3(0.0);
uniform vec4 key_color = vec4(0.0);
uniform float glow = 0.0;
// Il cuore della lanterna del domatore: la sua fiamma resta accesa, come i rossi.
uniform vec3 lamp_at = vec3(0.0, -1000.0, 0.0);
uniform vec3 glow_at = vec3(0.0);
uniform float glow_reach = 5.0;
uniform vec3 glow_color : source_color = vec3(1.0, 0.10, 0.05);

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

vec3 seen_at(vec2 uv, mat4 inv_projection) {
	vec4 seen = inv_projection * vec4(vec3(uv, texture(depth_map, uv).r) * 2.0 - 1.0, 1.0);
	return seen.xyz / seen.w;
}

// Da che parte guarda la superficie: la si ricava dai punti vicini, scegliendo il lato senza salti.
vec3 facing(vec2 uv, vec2 texel, vec3 mid, mat4 inv_projection) {
	vec3 l = mid - seen_at(uv - vec2(texel.x, 0.0), inv_projection);
	vec3 r = seen_at(uv + vec2(texel.x, 0.0), inv_projection) - mid;
	vec3 u = mid - seen_at(uv - vec2(0.0, texel.y), inv_projection);
	vec3 d = seen_at(uv + vec2(0.0, texel.y), inv_projection) - mid;
	vec3 across = abs(l.z) < abs(r.z) ? l : r;
	vec3 down = abs(u.z) < abs(d.z) ? u : d;
	return normalize(cross(down, across));
}

void fragment() {
	vec3 near = seen_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 at = (INV_VIEW_MATRIX * vec4(near, 1.0)).xyz;
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	float far = min(length(at - eye), 400.0);
	vec3 way = normalize(at - eye);
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float red = smoothstep(0.12, 0.5, c.r - max(c.g, c.b)) * step(c.g, c.r * 0.45);
	red = max(red, smoothstep(0.5, 0.65, max(c.r, max(c.g, c.b))) * (1.0 - smoothstep(0.20, 0.26, length(at - lamp_at))));
	vec3 plain = c;
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, 0.72) * mix(mist.w, 1.0, red);
	c *= mix(1.0 - dark, 1.0, red);
	if (far < 120.0 && rim + key_color.r + key_color.g + key_color.b + glow > 0.0) {
		vec3 side = (INV_VIEW_MATRIX * vec4(facing(SCREEN_UV, 1.0 / VIEWPORT_SIZE, near, INV_PROJECTION_MATRIX), 0.0)).xyz;
		vec3 body = plain + 0.05;
		c += body * key_color.rgb * max(dot(side, normalize(key_way + vec3(0.0, 0.0001, 0.0))), 0.0);
		c += disc_color * rim * (1.0 - dark) * max(dot(side, normalize(moon)) + 0.25, 0.0) * pow(1.0 - clamp(dot(side, -way), 0.0, 1.0), 2.5);
		vec3 lamp = glow_at - at;
		float reach = clamp(1.0 - length(lamp) / glow_reach, 0.0, 1.0);
		c += body * glow_color * glow * reach * reach * (0.25 + max(dot(side, normalize(lamp)), 0.0));
	}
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
	air *= 1.0 - dark;
	vec3 color = mix(c, air, thick * (1.0 - red * (sky ? 0.0 : 0.75)));
	// Un filo di grana, se no il cielo si divide a strisce.
	color += (rnd(floor(FRAGCOORD.xy / 2.0)) - 0.5) * 0.012;
	ALBEDO = color;
	ALPHA = strength;
}
