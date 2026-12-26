// L'allarme del duello (docs/PIANO_ALLARME.md): la scena diventa rosso scuro (nera
// per l'attacco speciale: i tre colori li dà duel_alarm_veil.gd) e i
// bordi si chiudono, più forte a ogni battito. Quello che è già rosso acceso
// (gli occhi del boss) resta com'è.
shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount = 0.0;
uniform float pulse = 0.0;
uniform vec3 deep : source_color = vec3(0.07, 0.0, 0.03);
uniform vec3 middle : source_color = vec3(0.62, 0.06, 0.16);
uniform vec3 high : source_color = vec3(1.0, 0.62, 0.6);

void fragment() {
	vec3 seen = texture(screen, SCREEN_UV).rgb;
	float light = dot(seen, vec3(0.32, 0.46, 0.22));
	vec3 red = mix(deep, middle, smoothstep(0.02, 0.45, light));
	red = mix(red, high, smoothstep(0.42, 0.95, light));
	float hot = smoothstep(0.35, 0.65, seen.r - max(seen.g, seen.b));
	vec3 color = mix(seen, red, amount * (1.0 - hot));
	float away = length((SCREEN_UV - vec2(0.5)) * vec2(1.15, 1.0));
	float edge = smoothstep(0.36, 0.78, away) * (1.0 - hot);
	color = mix(color, deep, edge * amount * (0.6 + 0.25 * pulse));
	COLOR = vec4(color, 1.0);
}
