// La luce di un fuoco fatuo sull'erba: un disco a fasce, steso a terra. Di ogni copia (INSTANCE_CUSTOM): x il suo
// momento, y se è una coppia, z quanto è accesa.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;

uniform float clock = 0.0;
uniform vec2 tamer = vec2(0.0);
uniform vec2 betray = vec2(10.0, 20.0);
uniform vec3 cold : source_color = vec3(0.16, 0.46, 0.80);
uniform vec3 hot : source_color = vec3(0.60, 0.06, 0.05);
uniform float strength = 0.5;

varying flat vec3 mine;
varying flat float eyes;

void vertex() {
	mine = INSTANCE_CUSTOM.xyz;
	eyes = mine.y * (1.0 - smoothstep(betray.x, betray.y, distance(MODEL_MATRIX[3].xz, tamer)));
}

void fragment() {
	float far = length(UV - 0.5) * 2.0;
	float beat = 0.9 + 0.1 * sin(clock * 7.0 + mine.x * 30.0);
	float light = floor(clamp(1.0 - far / beat, 0.0, 1.0) * 4.0 + 0.5) / 4.0;
	ALBEDO = mix(cold, hot, eyes) * light * light * strength * mine.z;
}
