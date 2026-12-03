shader_type spatial;
// Effetti in piedi davanti alla camera (scoppi, fiamme, spuntoni): stanno
// sempre sopra il resto, perché la loro parte bassa scenderebbe sotto il pavimento.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;

#include "res://shaders/vfx_sheet.gdshaderinc"
