// I miasmi della palude (prova sulla brughiera, D8): nuvole basse a toni piatti che
// respirano; l'onda del terreno nuovo le spinge via e le dirada.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords;
#include "res://shaders/moor.gdshaderinc"
uniform vec3 tint : source_color;
uniform vec3 cam_right = vec3(1, 0, 0);
uniform vec3 cam_up = vec3(0, 1, 0);
uniform vec3 wave = vec3(0.0);
uniform float left = 1.0;
varying float gone;
varying float seed;
varying vec2 feet;

void vertex() {
	feet = MODEL_MATRIX[3].xz;
	seed = INSTANCE_CUSTOM.y;
	float size = INSTANCE_CUSTOM.x;
	vec2 away = feet - wave.xy;
	gone = wave.z > 0.0 ? smoothstep(-1.0, 7.0, wave.z - length(away)) : 0.0;
	vec2 drift = vec2(sin(clock * 0.22 + seed * 40.0), cos(clock * 0.17 + seed * 23.0)) * 1.3 + away / max(length(away), 0.1) * gone * 7.0;
	feet += drift;
	vec2 q = vec2(UV.x - 0.5, 1.0 - UV.y);
	VERTEX = vec3(feet.x, ground_at(feet) - 0.1, feet.y) + (cam_right * q.x * 1.5 + cam_up * q.y * 0.62) * size * (1.0 + gone * 0.5);
}

void fragment() {
	vec2 q = floor(UV * vec2(48.0, 22.0)) / vec2(48.0, 22.0);
	vec2 p = q * vec2(3.6, 1.8) + vec2(seed * 50.0 - clock * 0.12, seed * 20.0 + clock * 0.1);
	float body = 1.0 - length((q - vec2(0.5, 0.56)) * vec2(2.0, 2.2));
	float k = body + (fbm(p) - 0.5) * 1.1 - gone * 0.9;
	float cloud = smoothstep(0.16, 0.24, k) * 0.24 + smoothstep(0.46, 0.52, k) * 0.2;
	vec3 c = mix(tint * vec3(0.5, 0.56, 0.5), tint * 0.95, smoothstep(0.42, 0.52, k));
	ALBEDO = aired(c, length(VERTEX), feet);
	ALPHA = cloud * left * smoothstep(1.0, 0.82, UV.y) * (1.0 - gone);
}
