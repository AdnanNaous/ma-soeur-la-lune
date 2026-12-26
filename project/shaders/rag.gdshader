shader_type canvas_item;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
// a carpet that nobody has taken care of: torn edges, holes, a worn path in the middle. UV.x runs along it in units of 100, UV.y across
#include "res://shaders/air.gdshaderinc"
global uniform vec4 amb : source_color;
global uniform vec4 moon : source_color;
uniform vec4 tint : source_color = vec4(0.34,0.03,0.05,1.0);
varying vec3 alb;
void fragment(){
	vec2 p = vec2(UV.x,UV.y*0.9); vec3 n1 = texture(noise_tex,p*0.11).rgb, n2 = texture(noise_tex,p*0.53+0.2).rgb, n3 = texture(noise_tex,p*vec2(2.3,3.1)).rgb;
	float e = 0.5-abs(UV.y-0.5); float rag = n1.r*0.5+n2.g*0.35+n3.b*0.15; float cut = (rag-0.36)*0.62; float gone = n1.g*0.60+n2.r*0.28+n3.r*0.12;
	float a = smoothstep(0.0,0.018,e-cut)*(1.0-smoothstep(0.590,0.605,gone))*smoothstep(0.0,0.5,COLOR.a+n2.b*0.6-0.4);
	vec3 c = tint.rgb*(0.45+1.0*n2.b)*(0.75+0.5*n3.g); float worn = smoothstep(0.34,0.05,abs(UV.y-0.5))*smoothstep(0.30,0.62,n1.b*0.5+n2.r*0.5); c = mix(c,vec3(dot(c,vec3(0.4)))*vec3(0.95,0.76,0.72)+0.010,worn*0.7);
	c = mix(c,vec3(0.26,0.17,0.07),smoothstep(0.022,0.0,abs(e-0.11))*smoothstep(0.35,0.60,n2.g+n3.r*0.2)*0.8); c *= mix(0.45,1.0,smoothstep(0.0,0.07,e-cut))*mix(0.35,1.0,smoothstep(0.605,0.55,gone)); c *= 1.0-0.55*smoothstep(0.55,0.75,n1.r*0.6+n2.g*0.4);
	alb = c; NORMAL_MAP = vec3(0.5+(n3.r-0.5)*0.5,0.62+(n3.g-0.5)*0.4,0.85); COLOR = vec4(c*(amb.rgb*1.25+moon.rgb*0.55),a);
}
void light(){ float nl = max(0.0,dot(NORMAL,normalize(vec3(LIGHT_DIRECTION.xy,max(LIGHT_DIRECTION.z,0.25))))); LIGHT = vec4(LIGHT_COLOR.rgb*LIGHT_ENERGY*alb*(0.15+1.15*nl),LIGHT_COLOR.a); }
