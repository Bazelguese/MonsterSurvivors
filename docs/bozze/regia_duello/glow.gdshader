shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, depth_test_disabled;
uniform int kind=0; uniform vec3 color : source_color = vec3(1.0); uniform float amount=0.0; uniform float t=0.0; uniform float spin=0.0;
float h(float x){ return fract(sin(x*91.7)*4375.5); }
void fragment(){
	vec2 p=UV*2.0-1.0; float s=sin(spin),c=cos(spin); p=mat2(vec2(c,s),vec2(-s,c))*p; p=(floor(p*72.0)+.5)/72.0;
	float d=length(p),a=atan(p.y,p.x),v=0.0;
	if(kind==0){ v=pow(max(1.0-d,0.0),2.4); }
	if(kind==1){ // fendente: mezzaluna che si apre
		float o=length(p)-.82, i=length(p-vec2(-.16,.13))-.72; float m=smoothstep(.02,-.02,o)*smoothstep(-.02,.03,i);
		float sweep=smoothstep(t*6.6-3.4,t*6.6-3.9,a)*smoothstep(t*6.6-6.4,t*6.6-4.6,a); v=m*sweep*2.4; }
	if(kind==2){ // stella d'impatto
		float r=.16; for(int k=0;k<2;k++){ vec2 q=k==0?p:mat2(vec2(.8,.6),vec2(-.6,.8))*p*1.45; v=max(v,smoothstep(.02,-.01,abs(q.x)*abs(q.y)*26.0+max(abs(q.x),abs(q.y))*.42-.36)); } v+=pow(max(1.0-d,0.0),3.0)*.8; }
	if(kind==3){ // raggi
		float k=floor((a+3.1416)/6.2832*34.0); float w=h(k); float in_=.22+.5*t+w*.25; v=step(.55,h(k+7.0))*smoothstep(in_,in_+.08,d)*smoothstep(1.0,.72,d)*step(abs(fract((a+3.1416)/6.2832*34.0)-.5),.5*(1.0-d)*.9+.04)*1.6; }
	if(kind==4){ float r=abs(d-mix(.15,.92,t)); v=smoothstep(.10*(1.0-t)+.015,.0,r)*1.5+smoothstep(.3,.0,r)*.3; }
	ALBEDO=mix(color,vec3(1.0),clamp(v-1.0,0.0,1.0)*.85); ALPHA=clamp(v,0.0,1.0)*amount;
}
