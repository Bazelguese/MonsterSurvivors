// I pezzi solidi della scena dell'evoluzione (lastre di pietra, piastre, felci): pochi piani netti a tre toni,
// senza luci di Godot. Il tono lo dà il verso della faccia; COLOR.r lo scurisce o schiarisce un poco (0.5 = niente),
// COLOR.g = quanto è una faccia di dentro, che prende la luce dell'involucro.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 ramp[4] : source_color;
uniform vec3 inner : source_color = vec3(1.0, 0.7, 0.3);
// Quanta luce viene da dentro, e quanto è acceso tutto il pezzo (0 = niente).
uniform float glow = 0.0;
uniform float flash = 0.0;
// Il filo chiaro sui bordi alti (metallo), e quanto è lucido.
uniform float shine = 0.0;

varying vec3 way;
varying flat vec3 mine;

void vertex() {
	way = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	mine = COLOR.rgb;
}

void fragment() {
	// Il verso che si vede: una faccia non dà mai le spalle a chi guarda.
	vec3 facing = normalize(way);
	facing = facing.z < 0.0 ? -facing : facing;
	// La luce viene da sopra, dalla parte sinistra di chi guarda, come nei disegni.
	float k = dot(facing, normalize(vec3(-0.45, 0.75, 0.5))) * 0.5 + 0.5 + (mine.r - 0.5);
	vec3 color = k > 0.86 ? ramp[3] : k > 0.62 ? ramp[2] : k > 0.36 ? ramp[1] : ramp[0];
	if (shine > 0.0) {
		// Una striscia di riflesso, ferma rispetto a chi guarda.
		float band = abs(facing.x * 0.8 + facing.y * 0.6 - 0.42);
		color = mix(color, ramp[3], shine * step(band, 0.06));
	}
	color = mix(color, inner * (0.55 + 0.45 * k), clamp(mine.g * glow, 0.0, 1.0));
	color = mix(color, inner, clamp(flash, 0.0, 1.0));
	ALBEDO = color;
}
