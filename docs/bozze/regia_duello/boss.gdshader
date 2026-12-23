shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha;
uniform sampler2DArray sprites : source_color, filter_linear_mipmap;
uniform float anim_time=0.0; uniform float mirrored=1.0; uniform float flash=0.0; uniform float eyes_up=0.0;
uniform vec3 key_color : source_color = vec3(0.0);
#include "res://shaders/corruption.gdshaderinc"
#include "res://spike/figure.gdshaderinc"
void vertex(){ deform(VERTEX); }
void fragment(){
	vec2 uv=vec2(mirrored>0.0?UV.x:1.0-UV.x,UV.y);
	vec4 x=texture(sprites,vec3(uv,0.0));
	float e=clamp(x.a-texture(sprites,vec3(uv+vec2(.006,-.011),0.0)).a,0.0,1.0);
	float l=clamp(x.a-texture(sprites,vec3(uv+vec2(-.02,.006),0.0)).a,0.0,1.0);
	vec3 c=corrupted_color(uv,0.0,mirrored,vec2(0.0));
	float m0=texture(eye_masks,vec3(uv,0.0)).r; c*=mix(.50+.25*(1.0-UV.y),1.0,clamp(m0*3.0,0.0,1.0)); c+=vec3(.80,.74,1.0)*e*.6 + key_color*(l*1.6+x.rgb*.5+.12);
	float m=texture(eye_masks,vec3(uv,0.0)).r; c+=vec3(1.0,.12,.06)*m*eyes_up*2.0;
	ALBEDO=mix(c,vec3(1.0),clamp(flash,0.0,1.0)); ALPHA=x.a; ALPHA_SCISSOR_THRESHOLD=.5;
}
