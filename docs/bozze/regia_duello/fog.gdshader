shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform vec3 color : source_color=vec3(.35,.22,.6); uniform float amount=.5; uniform float t=0.0; uniform float seed=0.0;
float h(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void fragment(){ vec2 p=vec2(UV.x*7.0+t*.10+seed,UV.y*2.0); float v=n(p)*.5+n(p*2.2+vec2(t*.13,0))*.32+n(p*4.7)*.18;
	float m=smoothstep(.32,.85,v)*smoothstep(0.0,.75,UV.y)*smoothstep(1.0,.82,UV.y)*smoothstep(0.0,.18,UV.x)*smoothstep(1.0,.82,UV.x); ALBEDO=color; ALPHA=m*amount; }
