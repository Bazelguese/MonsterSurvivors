shader_type spatial;
// Effetti stesi a terra (ventate, getti): i mostri che ci stanno sopra li coprono.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

#define ON_GROUND
#include "res://shaders/vfx_sheet.gdshaderinc"
