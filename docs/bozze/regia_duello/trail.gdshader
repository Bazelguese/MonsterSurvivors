shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
#include "res://spike/figure.gdshaderinc"
uniform sampler2D sprite : source_color, filter_linear_mipmap, repeat_disable;
uniform bool flip=false; uniform vec3 color : source_color; uniform float alpha=0.0;
void vertex(){ deform(VERTEX); }
void fragment(){ vec2 uv=UV; if(flip) uv.x=1.0-uv.x; vec4 x=texture(sprite,uv); ALBEDO=color*(.35+x.r); ALPHA=x.a*alpha; }
