shader_type canvas_item;
render_mode unshaded, blend_add;
// the air round a lamp: fog that drifts through the light
#include "res://shaders/air.gdshaderinc"
uniform vec4 col : source_color = vec4(1.0,0.56,0.26,1.0);
uniform float power = 0.4;
uniform float seed = 0.0;
varying vec2 wpos;
void vertex(){ wpos=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; }
void fragment(){
	vec2 p = (UV-0.5)*2.0; float r = length(p); float t = TIME*0.014; float n = texture(noise_tex,wpos*vec2(0.0011,0.0019)+vec2(t,-t*0.7)+seed).r*0.6+(airq > 0.3 ? texture(noise_tex,wpos*vec2(0.0031,0.0050)+vec2(t*2.3,-t*1.6)+seed).g : 0.5)*0.4;
	float f = max(0.0,1.0-r); float g = f*f*(0.55+0.45*f); float fl = 1.0+0.06*sin(TIME*9.0+seed*30.0)+0.04*sin(TIME*21.0+seed*70.0);
	COLOR = vec4(col.rgb*power*fl*(g*(0.24+0.46*smoothstep(0.25,0.75,n))+pow(f,6.0)*0.50),1.0);
}
