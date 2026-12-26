shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
#include "res://spike/figure.gdshaderinc"
uniform sampler2D sprite : source_color, filter_linear_mipmap, repeat_disable;
uniform bool flip=false;
uniform vec3 night : source_color = vec3(.62,.60,.92);
uniform vec3 rim_color : source_color = vec3(.72,.45,1.0);
uniform vec2 rim_dir = vec2(1.0,-.35);
uniform float rim = 1.0;
uniform vec3 key_color : source_color = vec3(0.0);
uniform vec3 solid : source_color = vec3(1.0);
uniform float solid_amount = 0.0;
uniform float alpha = 1.0;
void vertex(){ deform(VERTEX); }
void fragment(){
	vec2 uv=UV; if(flip) uv.x=1.0-uv.x;
	vec4 x=texture(sprite,uv);
	vec2 rd=rim_dir*vec2(flip?-1.0:1.0,1.0)*.022;
	float edge=clamp(x.a-texture(sprite,uv+rd).a,0.0,1.0)*.9+clamp(x.a-texture(sprite,uv+rd*2.2).a,0.0,1.0)*.45;
	float up=1.0-UV.y;
	vec3 c=x.rgb*mix(night*.82,vec3(1.0,.98,1.02),smoothstep(-.1,.75,up));
	c+=x.rgb*key_color*1.2+key_color*edge*.9;
	c+=rim_color*edge*rim;
	c=mix(c,solid,solid_amount);
	ALBEDO=c; ALPHA=x.a*alpha; ALPHA_SCISSOR_THRESHOLD=.5*min(alpha*1.6,1.0);
}
