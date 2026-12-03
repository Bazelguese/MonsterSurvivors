shader_type spatial;
// Effetti in piedi davanti alla camera (scoppi, fiamme, spuntoni, proiettili).
// Un mostro che sta davanti all'effetto lo copre; l'effetto copre chi gli sta
// dentro o dietro.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;

#include "res://shaders/vfx_sheet.gdshaderinc"
