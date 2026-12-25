shader_type canvas_item;
render_mode unshaded;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
// ground mist: rolls along the street, opens around whoever walks through it and curls shut behind
global uniform float wind;
global uniform vec4 push;
global uniform vec3 lan;
global uniform vec4 moon : source_color;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 col : source_color = vec4(0.17,0.21,0.31,1.0);
uniform float density = 0.6;
varying vec2 wpos;
void vertex(){ wpos=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; }
void fragment(){
	vec2 d = wpos-push.xy; float r = length(d*vec2(1.0,1.5)); float near = exp(-r*r/15000.0);
	vec2 q = wpos + vec2(-d.y,d.x)*near*(1.6+0.8*sin(TIME*1.3)) - vec2(push.z*120.0,0.0)*near; float t = TIME*0.016;
#if LQ >= 2
	vec2 w = (texture(noise_tex,q*vec2(0.0011,0.0031)+vec2(t,-t*0.6)).gb-0.5)*0.10;
	float n = texture(noise_tex,q*vec2(0.0009,0.0036)+w+vec2(-t*1.7,t*0.2)).r*0.55+texture(noise_tex,q*vec2(0.0024,0.0088)+w*1.6+vec2(-t*2.8,-t*0.4)).g*0.30+texture(noise_tex,q*vec2(0.0062,0.019)+vec2(-t*4.6,t)).r*0.15;
#else
	float n = texture(noise_tex,q*vec2(0.0009,0.0036)+vec2(-t*1.7,t*0.2)).r*0.62+texture(noise_tex,q*vec2(0.0026,0.0094)+vec2(-t*2.8,-t*0.4)).g*0.38;
#endif
	float body = smoothstep(0.0,0.62,UV.y)*smoothstep(1.0,0.70,UV.y)*smoothstep(0.0,0.22,UV.x)*smoothstep(1.0,0.78,UV.x);
	float a = smoothstep(0.34-0.20*UV.y,0.80,n)*body*density*(1.0-0.93*near);
	float l = distance(wpos,lan.xy); vec3 c = col.rgb*(0.8+0.5*n)+moon.rgb*0.05*n+vec3(1.0,0.50,0.20)*lan.z*exp(-l*l/60000.0)*0.34;
	COLOR = vec4(c,clamp(a,0.0,1.0));
}
