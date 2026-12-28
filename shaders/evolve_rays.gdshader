// La luce attorno al mostro che evolve: un alone morbido e i raggi, aperti verso l'alto come un'alba.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

uniform float clock = 0.0;
uniform vec3 cream : source_color;
uniform vec3 warm : source_color;
// Quanto è forte l'alone e quanto è largo (parte del foglio); quanto sono forti i raggi e fin dove arrivano.
uniform float halo = 0.0;
uniform float wide = 0.3;
uniform float rays = 0.0;
uniform float reach = 0.5;
// Dove sono i piedi sul foglio (-1 = in fondo): lì la luce sfuma, se no il terreno la taglia con una riga.
uniform float feet = -0.3;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float far = length(p);
	float soft = exp(-far * far / max(wide * wide, 0.0001));
	float angle = atan(p.x, p.y);
	float beams = pow(0.5 + 0.5 * sin(angle * 7.0 + clock * 0.35), 3.0) * 0.6
		+ pow(0.5 + 0.5 * sin(angle * 12.0 - clock * 0.27 + 1.7), 4.0) * 0.5
		+ pow(0.5 + 0.5 * sin(angle * 19.0 + clock * 0.5 + 4.0), 5.0) * 0.3;
	float up = mix(0.25, 1.0, smoothstep(-0.35, 0.75, cos(angle)));
	float fades = pow(clamp(1.0 - far / max(reach, 0.001), 0.0, 1.0), 1.4);
	vec3 light = mix(warm, cream, soft) * soft * halo + mix(warm, cream, fades * 0.7) * beams * up * fades * rays;
	ALBEDO = light * smoothstep(1.0, 0.75, far) * smoothstep(feet - 0.02, feet + 0.2, p.y);
}
