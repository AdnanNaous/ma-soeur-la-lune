shader_type canvas_item;
render_mode unshaded;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
// a bank of fog with a body: it is brighter on the side the moon is on and dark inside, it moves in more than one direction, and a lantern lights it from within
#include "res://shaders/air.gdshaderinc"
global uniform vec3 lan;
global uniform vec2 moon_dir;
global uniform vec4 moon : source_color;
uniform vec4 col : source_color = vec4(0.20,0.26,0.36,1.0);
uniform vec4 col2 : source_color = vec4(0.55,0.12,0.12,1.0);
uniform float density = 0.5;
uniform vec2 scale = vec2(0.00042,0.00105);
uniform float speed = 1.0;
uniform float lit = 1.0;
varying vec2 wpos;
void vertex(){ wpos=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; }
float body(vec2 p, float t){ return texture(noise_tex, p+vec2(t*1.5,t*0.10)).r*0.58 + texture(noise_tex, p*2.5+vec2(t*2.7,-t*0.3)).g*0.42; }
void fragment(){
	vec2 p = wpos*scale; float t = TIME*0.012*speed; float n; float sh = 0.55;
#if LQ >= 4   // warped, three octaves, and shade inside the bank
	p += (texture(noise_tex,p*0.8+vec2(-t*0.4,t*0.25)).gb-0.5)*0.17; n = body(p,t)*0.86 + texture(noise_tex, p*6.3+vec2(t*4.3,t*0.5)).r*0.14;
	sh = clamp(0.52+(n-body(p+vec2(moon_dir.x,-moon_dir.y)*0.045,t))*2.4,0.0,1.0);
#elif LQ == 3   // the shade is worked out on the big shapes only
	{ vec2 q = p+vec2(t*1.5,t*0.10); float a0 = texture(noise_tex,q).r; n = a0*0.58+texture(noise_tex,p*2.5+vec2(t*2.7,-t*0.3)).g*0.42; sh = clamp(0.52+(a0-texture(noise_tex,q+vec2(moon_dir.x,-moon_dir.y)*0.045).r)*2.2,0.0,1.0); }
#elif LQ == 2
	n = body(p,t); sh = clamp(0.25+n*0.65,0.0,1.0);
#else
	n = texture(noise_tex,p*1.35+vec2(t*1.9,t*0.10)).r; sh = 0.30+n*0.5;
#endif
	float v = smoothstep(0.0,0.60,UV.y)*smoothstep(1.0,0.66,UV.y); float e = smoothstep(0.0,0.30,UV.x)*smoothstep(1.0,0.70,UV.x);
	float den = clamp(smoothstep(0.26,0.76,n)*v*e*density*(0.45+0.55*air_at(wpos.x)),0.0,1.0);
	vec3 c = mix(col.rgb, col2.rgb, smoothstep(0.42,0.85,n)*(0.35+0.4*(1.0-UV.y))); c *= 0.58+0.84*sh; c += moon.rgb*0.045*sh*sh*lit;
	float d = distance(wpos, lan.xy)/300.0; c += vec3(1.0,0.50,0.19)*lan.z*(exp(-d*d*1.6)*0.42+exp(-d*d*9.0)*0.30)*lit*(0.45+0.9*n);
	COLOR = vec4(c, den*COLOR.a);
}
