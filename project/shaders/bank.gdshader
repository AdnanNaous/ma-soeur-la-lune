shader_type canvas_item;
render_mode unshaded;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
#include "res://shaders/air.gdshaderinc"
// earth nearer to the lens than the street: same material, less light, slightly out of focus, a cold rim where the moon catches its edge
global uniform vec4 amb : source_color;
global uniform vec4 moon : source_color;
global uniform vec2 moon_dir;
global uniform vec3 lan;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D nrm : repeat_enable, filter_linear_mipmap;
uniform float dark = 0.4;
uniform float soft = 1.0;
varying vec2 wpos;
void vertex(){ wpos = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; }
void fragment(){
	vec4 c = textureLod(tex,UV,soft); vec3 n = textureLod(nrm,UV,soft).rgb*2.0-1.0;
	float nl = max(0.0,dot(n,normalize(vec3(moon_dir,0.30))));
	vec3 col = c.rgb*dark*(amb.rgb*(0.35+0.8*max(0.0,n.y))+moon.rgb*nl*0.9)*(0.75+0.5*texture(noise_tex,wpos*0.0009).r)*COLOR.r*COLOR.r;
	float d = distance(wpos,lan.xy); col += c.rgb*vec3(1.0,0.52,0.22)*lan.z*exp(-d*d/52000.0)*dark*0.9*COLOR.r;
	COLOR = vec4(col, smoothstep(0.25,0.75,c.a)*COLOR.a);
}
