shader_type spatial;
render_mode unshaded, cull_back;
// Il domatore in 3D: il tessuto dipinto a pixel, tre toni di luce netti e un filo chiaro sul
// bordo. Nessuna luce di Godot, come il resto del gioco. Numeri: data/config/tamer_model.tres.

uniform sampler2D cloth : source_color, filter_nearest_mipmap;
// Da dove arriva la luce, vista da chi guarda.
uniform vec3 light_from = vec3(-0.45, 0.75, 0.5);
uniform vec3 tone_dark : source_color = vec3(1.0);
uniform vec3 tone_middle : source_color = vec3(1.0);
uniform vec3 tone_light : source_color = vec3(1.0);
uniform float step_low = 0.4;
uniform float step_high = 0.7;
uniform vec3 rim_color : source_color = vec3(1.0);
uniform float rim_strength = 0.0;
uniform float rim_from = 0.7;
// Il lampo di quando è colpito: 0 = niente, 1 = tutto di quel colore.
uniform vec3 hit_color : source_color = vec3(1.0);
uniform float hit_flash = 0.0;

void fragment() {
	vec3 n = normalize(NORMAL);
	float lit = dot(n, normalize(light_from)) * 0.5 + 0.5;
	vec3 tone = mix(tone_dark, tone_middle, smoothstep(step_low - 0.02, step_low + 0.02, lit));
	tone = mix(tone, tone_light, smoothstep(step_high - 0.02, step_high + 0.02, lit));
	vec3 color = texture(cloth, UV).rgb * tone;
	// Il filo di luce solo dalla parte illuminata.
	float edge = 1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	color = mix(color, rim_color, step(rim_from, edge) * step(step_low, lit) * rim_strength);
	ALBEDO = mix(color, hit_color, hit_flash);
}
