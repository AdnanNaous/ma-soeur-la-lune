shader_type canvas_item;
render_mode unshaded;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
global uniform float wind;
global uniform vec3 lan;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 col : source_color = vec4(0.20,0.26,0.36,1.0);
uniform vec4 col2 : source_color = vec4(0.55,0.12,0.12,1.0);
uniform float density = 0.5;
uniform vec2 scale = vec2(0.00042,0.00105);
uniform float speed = 1.0;
uniform float lit = 1.0;
varying vec2 wpos;
void vertex(){ wpos=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; }
void fragment(){
	vec2 p = wpos*scale; float t = TIME*0.011*speed;
	float n;
#if LQ >= 3
	// warped, three octaves (four on the strongest). below that two fetches carry the same drift
	p += (texture(noise_tex,p*0.9+vec2(t*0.5,-t*0.3)).gb-0.5)*0.16;
	n = texture(noise_tex, p+vec2(-t*1.5,t*0.10)).r*0.55 + texture(noise_tex, p*2.4+vec2(-t*2.7,-t*0.2)).g*0.29 + texture(noise_tex, p*5.7+vec2(-t*4.3,t*0.4)).r*0.16;
#if LQ >= 5
	n += (texture(noise_tex, p*13.0+vec2(-t*6.1,t*0.9)).b-0.5)*0.12;
#endif
#elif LQ >= 1
	n = texture(noise_tex, p+vec2(-t*1.5,t*0.10)).r*0.62 + texture(noise_tex, p*2.7+vec2(-t*2.7,-t*0.2)).g*0.38;
#else
	n = texture(noise_tex, p+vec2(-t*1.8,t*0.10)).r*0.72+0.13;
#endif
	float v = smoothstep(0.0,0.55,UV.y)*smoothstep(1.0,0.72,UV.y); float e = smoothstep(0.0,0.30,UV.x)*smoothstep(1.0,0.70,UV.x);
	float den = clamp(smoothstep(0.30,0.78,n)*v*e*density,0.0,1.0);
	vec3 c = mix(col.rgb, col2.rgb, smoothstep(0.42,0.85,n)*(0.35+0.4*(1.0-UV.y)));
	float d = distance(wpos, lan.xy)/300.0; c += vec3(1.0,0.52,0.20)*lan.z*exp(-d*d*1.6)*0.55*lit;
	COLOR = vec4(c, den*COLOR.a);
}
