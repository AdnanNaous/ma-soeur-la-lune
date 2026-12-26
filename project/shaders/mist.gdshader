shader_type canvas_item;
render_mode unshaded;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
// ground mist: rolls along the street, opens around whoever walks through it and curls shut behind
#include "res://shaders/air.gdshaderinc"
global uniform vec4 push;
global uniform vec3 lan;
global uniform vec4 moon : source_color;
global uniform vec2 moon_dir;
uniform vec4 col : source_color = vec4(0.17,0.21,0.31,1.0);
uniform float density = 0.6;
varying vec2 wpos;
void vertex(){ wpos=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; }
void fragment(){
	vec2 d = wpos-push.xy; float r = length(d*vec2(1.0,1.5)); float near = exp(-r*r/12000.0); float wk = wake_at(wpos.x);
	vec2 q = wpos + vec2(-d.y,d.x)*near*(1.6+0.8*sin(TIME*1.3)) - vec2(push.z*120.0,0.0)*near - vec2(wk*46.0,abs(wk)*26.0); float t = TIME*0.016;
#if LQ <= 1
	float n = texture(noise_tex,q*vec2(0.0012,0.0046)+vec2(t*2.0,t*0.2)).r; float sh = 0.35+0.4*n;
#elif LQ == 2
	float n = texture(noise_tex,q*vec2(0.0009,0.0036)+vec2(t*1.7,t*0.2)).r*0.62+texture(noise_tex,q*vec2(0.0024,0.0088)+vec2(t*2.8,-t*0.4)).g*0.38; float sh = 0.25+0.6*n;
#else
	vec2 w = (texture(noise_tex,q*vec2(0.0011,0.0031)+vec2(-t,-t*0.6)).gb-0.5)*0.10;
	float a0 = texture(noise_tex,q*vec2(0.0009,0.0036)+w+vec2(t*1.7,t*0.2)).r; float n = a0*0.55+texture(noise_tex,q*vec2(0.0024,0.0088)+w*1.6+vec2(t*2.8,-t*0.4)).g*0.30;
#if LQ >= 4
	n += texture(noise_tex,q*vec2(0.0062,0.019)+vec2(t*4.6,t)).r*0.15;
#else
	n += 0.075;
#endif
	float sh = clamp(0.5+(a0-texture(noise_tex,(q+vec2(moon_dir.x,-moon_dir.y)*34.0)*vec2(0.0009,0.0036)+w+vec2(t*1.7,t*0.2)).r)*1.7,0.0,1.0);
#endif
	float body = smoothstep(0.0,0.62,UV.y)*smoothstep(1.0,0.70,UV.y)*smoothstep(0.0,0.22,UV.x)*smoothstep(1.0,0.78,UV.x);
	float a = smoothstep(0.34-0.20*UV.y,0.80,n)*body*density*min(1.5,0.35+0.65*air_at(wpos.x))*(1.0-0.80*near)*(1.0-0.45*abs(wk)); vec2 ld = land_at(wpos);
	float l = distance(wpos,lan.xy); vec3 c = col.rgb*(0.50+0.45*n+0.55*sh)*mix(0.72,1.10,ld.x)+moon.rgb*0.10*sh*n*ld.x+vec3(1.0,0.50,0.20)*lan.z*(exp(-l*l/60000.0)*0.26+exp(-l*l/9000.0)*0.18);
	COLOR = vec4(c,clamp(a,0.0,1.0));
}
