uniform vec2 squash = vec2(1.0);
uniform float lean = 0.0;
uniform float breath = 0.0;
uniform float height = 2.0;
void deform(inout vec3 v){
	float k=clamp(v.y/height,0.0,1.0);
	v.x*=squash.x*(1.0+breath*sin(k*3.1416)*.9); v.y*=squash.y*(1.0+breath*.55);
	v.x+=lean*k*k*height;
}
