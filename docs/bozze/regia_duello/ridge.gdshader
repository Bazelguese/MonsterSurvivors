shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform vec3 low : source_color; uniform vec3 high : source_color; uniform float freq=6.0; uniform float base=.4; uniform float amp=.4; uniform float seed=0.0; uniform float jag=0.0;
float h(float x){ return fract(sin(x*127.1+seed*31.7)*43758.5); }
float n(float x){ float i=floor(x),f=fract(x); f=f*f*(3.0-2.0*f); return mix(h(i),h(i+1.0),f); }
void fragment(){ float x=UV.x*freq*6.0; float y=base+amp*(n(x)*.6+n(x*2.3)*.27+n(x*6.1)*.1);
	float tr=fract(x*9.0); float hh=h(floor(x*9.0)); y+=jag*hh*(1.0-abs(tr*2.0-1.0));
	float v=1.0-UV.y; if(v>y) discard; ALBEDO=mix(low,high,pow(clamp(v/y,0.0,1.0),1.6))+high*.35*smoothstep(.02,.0,y-v); }
