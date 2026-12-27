shader_type canvas_item;
// Dietro la pausa: la partita ferma, spenta e quasi senza colore, più chiara dietro al domatore.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float shown = 1.0;
uniform vec3 veil_near : source_color = vec3(0.04, 0.08, 0.095);
uniform vec3 veil_far : source_color = vec3(0.02, 0.035, 0.05);
uniform float near_strength = 0.25;
uniform float far_strength = 0.86;
uniform vec2 middle = vec2(0.3, 0.55);
uniform float gray = 0.75;
uniform float dark = 0.8;

void fragment() {
	vec3 seen = texture(screen, SCREEN_UV).rgb;
	float light = dot(seen, vec3(0.3, 0.59, 0.11));
	vec3 calm = mix(seen, vec3(light), gray) * dark;
	float away = smoothstep(0.0, 0.75, length((UV - middle) * vec2(1.0, 0.9)));
	calm = mix(calm, mix(veil_near, veil_far, away), mix(near_strength, far_strength, away));
	COLOR = vec4(mix(seen, calm, shown), 1.0);
}
