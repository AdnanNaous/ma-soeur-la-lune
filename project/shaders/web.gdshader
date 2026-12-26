shader_type canvas_item;
render_mode unshaded, blend_add;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
// a cobweb in a corner: threads from one point, sagging rings, half of them broken, dust on it, all of it breathing
#include "res://shaders/air.gdshaderinc"
global uniform vec3 lan;
uniform vec4 col : source_color = vec4(0.42,0.50,0.68,1.0);
uniform float seed = 0.0;
varying vec2 wpos;
void vertex(){ wpos=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; }
void fragment(){
	vec2 p = UV; float t = TIME; float sg = p.x*p.y*2.2; p += vec2(sin(t*0.9+seed*9.0+p.y*3.0),cos(t*0.7+seed*5.0+p.x*2.0))*0.016*sg*(1.0+3.0*abs(wind));
	float r = length(p); float a = atan(p.y,p.x)/1.5708; float n = 8.0; vec2 q = texture(noise_tex,p*0.7+seed).rg; float id = floor(a*n+q.r*0.5); float fa = fract(a*n+q.r*0.5);
	float w = fwidth(a*n)*0.8+0.004; float ray = smoothstep(w*1.6,0.0,min(fa,1.0-fa)); float ring = (r+0.10*sin(fa*3.1416)*r)*12.0; float wr = fwidth(ring)*0.8+0.004; float fr = fract(ring); float rg = smoothstep(wr*1.6,0.0,min(fr,1.0-fr));
	float keep = step(0.36,texture(noise_tex,vec2(floor(ring+0.5)*0.137+seed,id*0.093)).b); float fade = smoothstep(0.98,0.45,r+(q.g-0.5)*0.5)*smoothstep(0.0,0.05,r)*smoothstep(1.0,0.70,UV.x)*smoothstep(1.0,0.70,UV.y); float m = max(ray*0.8,rg*keep*0.6)*fade; float dust = smoothstep(0.42,0.8,q.g)*0.05*fade;
	float d = distance(wpos,lan.xy); vec3 c = col.rgb*0.13+vec3(1.0,0.56,0.26)*lan.z*exp(-d*d/52000.0)*0.55;
	COLOR = vec4(c*(m+dust)*col.a,1.0);
}
