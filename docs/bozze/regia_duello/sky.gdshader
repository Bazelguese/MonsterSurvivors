shader_type sky;
uniform vec3 moon=vec3(.8,.35,-.6); uniform float t=0.0; uniform float red=0.0;
float h(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void sky(){ float y=max(EYEDIR.y,0.0);
	vec3 c=mix(vec3(.40,.19,.60),vec3(.13,.09,.33),smoothstep(0.0,.28,y)); c=mix(c,vec3(.035,.03,.12),smoothstep(.2,.8,y));
	float a=atan(EYEDIR.z,EYEDIR.x); vec2 g=vec2(a*46.0,EYEDIR.y*60.0); vec2 i=floor(g); float s=step(.965,h(i))*smoothstep(.22,.0,length(fract(g)-.5)); c+=vec3(.8,.8,1.0)*s*(.4+.6*sin(t*2.0+h(i)*30.0))*smoothstep(.08,.3,y);
	float m=dot(EYEDIR,normalize(moon)); float disc=smoothstep(.9905,.9912,m); vec2 q=EYEDIR.xy*26.0; vec3 mc=mix(vec3(.93,.89,1.0),vec3(.78,.70,.95),smoothstep(.45,.75,n(q)));
	c+=vec3(.42,.28,.75)*pow(max(m,0.0),38.0)*.75+vec3(.55,.4,.85)*pow(max(m,0.0),220.0)*.5; c=mix(c,mc,disc);
	float cl=n(vec2(a*5.0+t*.02,y*22.0))*.6+n(vec2(a*13.0+t*.03,y*46.0))*.4; cl=smoothstep(.52,.8,cl)*smoothstep(.02,.12,y)*smoothstep(.6,.25,y); c=mix(c,vec3(.20,.12,.36)+vec3(.35,.25,.5)*pow(max(m,0.0),20.0),cl*.75);
	c=mix(c,c*vec3(1.5,.5,.75),red); COLOR=pow(c,vec3(1.25)); }
