shader_type spatial;
render_mode unshaded;
uniform vec2 boss; uniform vec2 tamer; uniform vec2 front; uniform vec2 crack_to;
uniform float t = 0.0;
uniform float corruption = 1.0;
uniform vec4 thread_color : source_color = vec4(1.0);
uniform float thread = 0.0;      // 0-1 quanto e' arrivato il filo domatore->mostro
uniform float thread_on = 0.0;
uniform float crack = -1.0;      // 0-1 crepa boss->domatore
uniform vec4 crack_color : source_color = vec4(1.0);
uniform vec4 wave[4];            // x,z,raggio,forza
uniform vec4 wave_color[4] : source_color;
uniform vec4 spot[4];            // x,z,raggio,forza
uniform vec4 spot_color[4] : source_color;
uniform float mark = 1.0;
uniform vec4 mark_color : source_color = vec4(1.0);
uniform float dim = 0.0;
varying vec3 wp;
float h(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fb(vec2 p){ return n(p)*.55+n(p*2.1+7.3)*.3+n(p*4.3+1.7)*.15; }
float seg(vec2 p, vec2 a, vec2 b, out float k){ vec2 d=b-a; k=dot(p-a,d)/dot(d,d); return length(p-a-d*clamp(k,0.0,1.0)); }
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 p = (floor(wp.xz*20.0)+0.5)/20.0;   // a quadretti, come gli sprite
	float g = fb(p*0.8), f = n(p*5.0), s=n(p*14.0);
	vec3 grass = mix(vec3(.085,.085,.19), vec3(.15,.155,.31), floor((g*.7+f*.3)*6.0)/6.0);
	grass += vec3(.03,.035,.07)*step(.78,s);
	vec2 mid=(boss+tamer)*.5;
	float rr=length((p-mid)*vec2(.86,1.15))+ (g-.5)*2.4;
	float bare = smoothstep(8.6,7.4,rr);
	vec3 earth = mix(vec3(.20,.165,.33), vec3(.31,.26,.46), floor((fb(p*1.7+3.0)*.75+s*.25)*5.0)/5.0);
	vec3 c = mix(grass,earth,bare*.85);
	// strada di luna
	c *= 0.72 + .5*smoothstep(9.0,0.0,length(p-mid));
	// terreno corrotto attorno al boss
	vec2 q=p-boss; float d=length(q), a=atan(q.y,q.x);
	float reach = 3.4*corruption + fb(vec2(a*2.0,1.0))*2.2*corruption;
	float inside = smoothstep(reach,reach-1.4,d);
	c = mix(c, vec3(.13,.03,.24)*(0.6+g), inside*.88);
	float w = n(p*1.3)*1.6;
	float vein = abs(sin(a*5.0+w*2.2+sin(d*1.6)*.7));
	float line = smoothstep(.10+.02*d,.0,vein)*smoothstep(reach+1.8,reach-1.2,d);
	float cell = abs(n(p*1.9)-.5); line=max(line, smoothstep(.035,.0,cell)*inside*.8);
	float pulse=.55+.45*sin(d*1.8-t*3.0);
	c += vec3(.72,.16,1.0)*line*pulse*1.6*corruption;
	c += vec3(.32,.07,.55)*exp(-d*.36)*corruption;
	// segno della punta
	vec2 mf=p-front; float md=length(mf), ma=atan(mf.y,mf.x)+t*.35;
	float ring=smoothstep(.05,.0,abs(md-1.45))+smoothstep(.09,.02,abs(md-1.22))*step(.42,fract(ma*8.0/6.2832))*.8;
	c += mark_color.rgb*ring*mark*.8 + mark_color.rgb*exp(-md*md*.55)*mark*.22;
	// filo
	float k; float sd=seg(p,tamer,front,k);
	float on=step(k,thread)*step(0.0,k)*thread_on;
	sd += (n(vec2(k*22.0,t*3.0))-.5)*.10;
	c += thread_color.rgb*(smoothstep(.07,.0,sd)*1.5+exp(-sd*5.0)*.5)*on;
	c += thread_color.rgb*exp(-length(p-mix(tamer,front,clamp(thread,0.0,1.0)))*2.2)*thread_on*step(thread,.995)*1.6;
	// crepa
	if(crack>=0.0){ float ck; float cd=seg(p,boss,crack_to,ck);
		vec2 dir=normalize(crack_to-boss), side=vec2(-dir.y,dir.x); float off=dot(p-boss,side);
		float zig=(n(vec2(ck*13.0,3.0))-.5)*1.5+(n(vec2(ck*39.0,9.0))-.5)*.5;
		float l=abs(off-zig*smoothstep(0.0,.12,ck)*smoothstep(1.0,.85,ck));
		float bz=(n(vec2(ck*24.0,21.0))-.5)*3.6; float l2=abs(off-bz);
		float vis=step(0.0,ck)*step(ck,crack); float head=exp(-abs(ck-crack)*10.0);
		c *= 1.0-.75*smoothstep(.42,.10,l)*vis;
		c += crack_color.rgb*vis*(smoothstep(.13,.02,l)*2.0+exp(-l*2.4)*(.35+head*1.3)+smoothstep(.05,.0,l2)*.7);
	}
	for(int i=0;i<4;i++){
		float r=length(p-wave[i].xy)-wave[i].z;
		c += wave_color[i].rgb*wave[i].w*(smoothstep(.16,.0,abs(r))*1.3+smoothstep(1.6,.0,-r)*step(r,0.0)*.35);
		float sr=length(p-spot[i].xy)/max(spot[i].z,.01);
		c += spot_color[i].rgb*spot[i].w*pow(max(1.0-sr,0.0),2.0)*(.55+g);
	}
	c *= 1.0-dim*.72;
	float far=length(wp.xz-mid); c=mix(c,vec3(.13,.08,.25),smoothstep(10.0,26.0,far));
	ALBEDO=pow(max(c,vec3(0.0)),vec3(1.3));
}
