shader_type canvas_item;
render_mode unshaded;
// the wall gave way here: stones are missing one by one, not along a line. Behind them there is another wall, further away, and cold air
#ifndef LQ
#define LQ 3
#endif
#include "res://shaders/air.gdshaderinc"
global uniform vec4 amb : source_color;
global uniform vec4 moon : source_color;
global uniform vec3 lan;
global uniform float camx;
uniform vec2 at = vec2(0.0);
uniform float r = 120.0;
uniform float seed = 0.0;
uniform vec4 air : source_color = vec4(0.05,0.075,0.12,1.0);
const vec2 BR = vec2(62.0,31.0);
varying vec2 wpos;
float hs(vec2 p){ return fract(sin(dot(p,vec2(41.3,289.1))+seed*7.7)*45758.5453); }
void vertex(){ wpos = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; }
float gone(vec2 c){ vec2 m = vec2((c.x+0.5-mod(c.y,2.0)*0.5)*BR.x,(c.y+0.5)*BR.y); return step(length(m*vec2(1.0,1.15))/r+(hs(c)-0.5)*0.62,0.78); }
void fragment(){
	vec2 p = wpos-at; vec3 n = texture(noise_tex,wpos*0.011+seed).rgb; vec3 n2 = texture(noise_tex,wpos*0.037+seed).rgb; p += (n.rg-0.5)*15.0+(n2.gb-0.5)*7.0;
	float row = floor(p.y/BR.y); float ox = mod(row,2.0)*0.5; vec2 c = vec2(floor(p.x/BR.x+ox),row); vec2 f = vec2(fract(p.x/BR.x+ox),fract(p.y/BR.y));
	float g = gone(c); float side = f.x > 0.5 ? 1.0 : -1.0; float up = max(gone(c+vec2(0.0,-1.0)),0.0), dn = gone(c+vec2(0.0,1.0)), lf = gone(c+vec2(-1.0,0.0)), rt = gone(c+vec2(1.0,0.0));
	// behind: stones of the inner wall, slower than the outer one, and fog that comes through
	vec2 q = wpos-vec2((camx-at.x)*-0.055,0.0); vec3 d = texture(noise_tex,q*vec2(0.0042,0.0075)+seed).rgb; float jx = abs(fract(q.x/86.0+floor(q.y/44.0)*0.5)-0.5), jy = abs(fract(q.y/44.0)-0.5); float joint = smoothstep(0.43,0.49,max(jx,jy)); float fog = texture(noise_tex,wpos*vec2(0.0031,0.0052)+vec2(TIME*0.021,-TIME*0.012)).g;
	vec3 col = amb.rgb*0.060*(0.5+d.r)*(1.0-0.6*joint)+air.rgb*smoothstep(0.30,0.85,fog)*0.62;
	float dl = distance(wpos,lan.xy); vec3 lamp = vec3(1.0,0.52,0.22)*lan.z*exp(-dl*dl/42000.0); col += lamp*0.05*(1.0-joint);
	// the thickness of the wall: dark under the stones above, light on the ones that still lie below
	float top = (1.0-up)*smoothstep(0.55,0.0,f.y); col *= 1.0-0.85*top; float low = (1.0-dn)*smoothstep(0.66,0.80,f.y); col = mix(col,(amb.rgb*0.17+moon.rgb*0.13+lamp*0.30)*(0.55+0.9*n2.r),low);
	float sl = (1.0-lf)*smoothstep(0.17,0.09,f.x), sr = (1.0-rt)*smoothstep(0.83,0.91,f.x); col = mix(col,(amb.rgb*0.085+moon.rgb*0.05+lamp*0.18)*(0.5+n2.g),max(sl,sr)*(1.0-low));
	// round it the stones that stayed are loose: their joints are open
	float jd = smoothstep(0.10,0.0,min(min(f.x,1.0-f.x),min(f.y,1.0-f.y)*0.5)); float close = max(max(up,dn),max(lf,rt)); float rimd = 1.0-smoothstep(0.8,1.35,length(p)/r);
	float a = mix(jd*(0.85*close+0.45*rimd)+0.22*close,1.0,g); a *= smoothstep(1.45,1.15,length(p)/r); vec3 o = mix(vec3(0.004,0.005,0.010),col,g);
	COLOR = vec4(o,a);
}
