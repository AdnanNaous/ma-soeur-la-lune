shader_type canvas_item;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
#include "res://shaders/air.gdshaderinc"
global uniform float camx;
global uniform vec4 amb : source_color;
global uniform vec4 moon : source_color;
global uniform vec2 moon_dir;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D nrm : repeat_enable, filter_linear_mipmap;
uniform float wet = 0.0;
global uniform float gobo;
global uniform sampler2D gobo_tex : repeat_enable, filter_linear_mipmap;
#if LQ >= 1
float branch(vec2 p, float w, float t){ if (gobo < 0.01) return 0.0; vec2 q = p*vec2(0.00062,0.00070)+vec2(p.y*0.00018,0.0); q += vec2(w*0.026+0.0085*sin(t*0.9+p.y*0.004)*(0.5+abs(w))+0.0040*sin(t*2.3+p.x*0.006),0.0050*sin(t*1.3+p.x*0.003)*(0.4+abs(w))); float a = texture(gobo_tex,q).r; float b = texture(gobo_tex,q*0.55+vec2(0.31+w*0.010,0.2)).r; return clamp(a*0.75+b*0.55,0.0,1.0)*gobo; }
#else
float branch(vec2 p, float w, float t){ return clamp(texture(gobo_tex,p*vec2(0.00062,0.00070)+vec2(p.y*0.00018+w*0.016,0.0)).r*1.05+0.10,0.0,1.0)*gobo; }
#endif
varying vec3 alb;
varying float wk;
varying vec2 wpos;
void vertex(){ wpos = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; VERTEX.x += (camx-VERTEX.x)*(COLOR.g-0.5); }
void fragment(){
	vec3 na = texture(noise_tex,vec2(wpos.x*0.00083,wpos.y*0.0016)).rgb; vec4 c = texture(tex, UV); vec4 nm = texture(nrm, UV);
#if LQ >= 2
	// two pieces of the same ground, torn along a ragged line, so no stone is ever seen twice in a row
	vec3 nb = texture(noise_tex,wpos*vec2(0.0058,0.0066)).rgb; float tk = smoothstep(0.485,0.515,na.b*0.7+nb.g*0.3); if (tk > 0.0) { vec2 U2 = vec2(UV.x*0.93+0.437,UV.y); c = mix(c,texture(tex,U2),tk); nm = mix(nm,texture(nrm,U2),tk); }
#endif
	NORMAL_MAP = nm.rgb;
	vec3 n; n.xy = nm.rg*2.0-1.0; n.z = sqrt(max(0.0,1.0-dot(n.xy,n.xy)));
	float macro = 0.78+0.44*na.r;
	float gr = dot(c.rgb,vec3(0.3,0.6,0.1)); c.rgb = mix(c.rgb,vec3(gr)*vec3(0.80,0.92,1.12),0.45);
	wk = pool_at(wpos)*COLOR.b*smoothstep(0.0,0.5,wet+0.35);
	vec2 ld = land_at(wpos); float ms = ld.x; float back = clamp((ld.y-wpos.y)/95.0,0.0,1.0)*step(0.5,land_o.z);
#if LQ >= 2
	float dirt = smoothstep(0.50,0.72,texture(noise_tex,wpos*vec2(0.0021,0.0040)+0.31).r*0.6+nb.b*0.4); // earth and moss that have crept over the stones
	c.rgb = mix(c.rgb,gr*vec3(0.42,0.50,0.40)+vec3(0.010,0.012,0.010),dirt*0.62);
#endif
	alb = c.rgb*COLOR.r*macro*mix(1.0,0.42,wk); float br = branch(wpos,wind,TIME);
	float nl = max(0.0, dot(n, normalize(vec3(moon_dir,0.35)))); nl = pow(nl,1.2);
	vec3 col = alb*(amb.rgb*(0.45+0.75*(n.y*0.5+0.5))*(1.0-0.35*br)*mix(0.78,1.05,ms) + moon.rgb*nl*0.82*(1.0-0.85*br)*mix(0.16,1.18,ms));
	col += moon.rgb*pow(nl,10.0)*0.09*wet*COLOR.r*ms;
	if (wk > 0.003) { vec2 rp = vec2(wpos.x*0.0024-camx*0.0009, wpos.y*0.020)+nm.rg*0.05; float sh = texture(noise_tex, rp+vec2(TIME*0.006,TIME*0.010)).r; // puddles hold the moonlight
	col += wk*(moon.rgb*(0.10+0.85*pow(smoothstep(0.45,0.80,sh),2.0))*(1.0-0.6*br)*mix(0.35,1.0,ms)+amb.rgb*0.16); }
	if (land_o.z > 0.5) col = mix(col,hazec.rgb*(0.7+0.5*ms),back*back*0.42*hazec.a); // the far edge of the road is already in the fog
	float e = COLOR.a; float a = 1.0; if (e < 0.99) { float ns = texture(noise_tex, wpos*0.006).g*0.6+texture(noise_tex, wpos*0.021).r*0.4; a = smoothstep(0.0,0.05, e*1.6 - ns); }
	COLOR = vec4(col, c.a*a);
}
void light(){
	vec3 L = normalize(vec3(LIGHT_DIRECTION.xy, max(LIGHT_DIRECTION.z,0.20)*0.8)); vec3 N = normalize(vec3(NORMAL.xy*1.45,NORMAL.z));
	float nl = pow(max(0.0,dot(N,L)),1.2); float sp = pow(max(0.0,dot(N,normalize(L+vec3(0.0,0.0,1.0)))),30.0)*wet;
	// standing water draws every lamp out into a trembling line under it; dry stone does not
	float st = 0.0; if (wk > 0.01) { float dx = LIGHT_DIRECTION.x/max(0.05,abs(LIGHT_DIRECTION.y))+NORMAL.x*0.16; st = exp(-dx*dx*26.0)*wk*0.85; }
	LIGHT = vec4(LIGHT_COLOR.rgb*LIGHT_ENERGY*(alb*(0.05+0.80*nl)*(1.0-0.5*wk)+sp*(0.05+0.42*wk)+vec3(st)), LIGHT_COLOR.a);
}
