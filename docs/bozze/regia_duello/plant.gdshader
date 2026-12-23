shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
uniform sampler2D sprite : source_color, filter_nearest, repeat_disable; uniform vec3 tint : source_color=vec3(1.0); uniform float sway=.05; uniform float t=0.0; uniform float gust=0.0; uniform vec3 key_color : source_color=vec3(0.0);
void vertex(){ float k=1.0-UV.y; vec3 w=(MODEL_MATRIX*vec4(0,0,0,1)).xyz; VERTEX.x+=k*k*sway*(sin(t*1.7+w.x*.9+w.z)+gust*6.0); }
void fragment(){ vec4 x=texture(sprite,UV); ALBEDO=x.rgb*tint+key_color*x.rgb*2.0; ALPHA=x.a; ALPHA_SCISSOR_THRESHOLD=.5; }
