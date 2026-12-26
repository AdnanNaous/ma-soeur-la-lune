shader_type canvas_item;
render_mode unshaded;
// the ground that runs back from the road into the fog. Every row lies further away than the one before it, so it slides slower and sinks deeper into the air
#ifndef LQ
#define LQ 3
#endif
#include "res://shaders/air.gdshaderinc"
global uniform float camx;
global uniform vec4 amb : source_color;
global uniform vec4 moon : source_color;
global uniform vec2 moon_dir;
global uniform vec3 lan;
global uniform float gobo;
global uniform sampler2D gobo_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D nrm : repeat_enable, filter_linear_mipmap;
uniform float gain = 1.0;
varying vec2 wpos;
varying vec2 at;       // place on the land itself, before the slide
void vertex(){ at = VERTEX; VERTEX.x += (camx-VERTEX.x)*COLOR.g; wpos = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; }
void fragment(){
	float far = COLOR.b; vec4 c = texture(tex,UV); vec4 nm = texture(nrm,UV);
#if LQ >= 2
	float tk = smoothstep(0.47,0.53,texture(noise_tex,at*vec2(0.0009,0.0024)+0.13).b*0.7+texture(noise_tex,at*0.0071).g*0.3); if (tk > 0.0) { vec2 U2 = vec2(UV.x*0.91+0.413,UV.y); c = mix(c,texture(tex,U2),tk); nm = mix(nm,texture(nrm,U2),tk); }
#endif
	vec3 n; n.xy = nm.rg*2.0-1.0; n.z = sqrt(max(0.0,1.0-dot(n.xy,n.xy))); vec2 ld = land_at(vec2(at.x,99999.0)); float ms = ld.x;
	float gr = dot(c.rgb,vec3(0.3,0.6,0.1)); c.rgb = mix(c.rgb,vec3(gr)*vec3(0.80,0.92,1.12),0.35)*gain; float br = 0.0;
	if (gobo > 0.01) { vec2 q = at*vec2(0.00062,0.0016); q.x += wind*0.026+0.0085*sin(TIME*0.9+at.y*0.004)*(0.5+abs(wind)); br = texture(gobo_tex,q).r*gobo; }
	float nl = pow(max(0.0,dot(normalize(vec3(n.xy*1.35,n.z)),normalize(vec3(moon_dir,0.40)))),1.2); float cav = smoothstep(0.25,0.95,n.z);
	vec3 col = c.rgb*(amb.rgb*(0.34+0.72*(n.y*0.5+0.5))*mix(0.55,1.05,cav)*(1.0-0.35*br)+moon.rgb*nl*1.05*(1.0-0.80*br)*mix(0.18,1.20,ms));
	float d = distance(wpos,lan.xy); col += c.rgb*vec3(1.0,0.52,0.22)*lan.z*exp(-d*d/46000.0)*0.55;
	// the fog lies in the hollows first and closes over everything at the end
	float f1 = texture(noise_tex,wpos*vec2(0.0010,0.0030)+vec2(TIME*0.012,-TIME*0.004)).g; float f = clamp(far*far*0.80+far*0.30*f1+0.10*f1,0.0,1.0)*min(1.0,hazec.a*1.1); col = mix(col,hazec.rgb*(0.80+0.50*ms*f1),f);
	COLOR = vec4(col,c.a*COLOR.a*smoothstep(1.02,0.86,far));
}
