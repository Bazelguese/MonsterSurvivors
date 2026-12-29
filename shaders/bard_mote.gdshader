// Le scintille della Bardatura: il mostro che si scioglie in luce ed entra nella bestia, o ne esce. Quadretti rivolti a
// chi guarda, col colore di ognuno (BardSparks).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * size, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * size, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * size, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	ALBEDO = COLOR.rgb;
}
