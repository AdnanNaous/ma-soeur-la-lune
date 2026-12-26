shader_type canvas_item;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
global uniform float wind;
global uniform float camx;
global uniform vec4 amb : source_color;
global uniform vec4 moon : source_color;
global uniform vec2 moon_dir;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D nrm : repeat_enable, filter_linear_mipmap;
uniform float wet = 0.0;
global uniform float gobo;
global uniform sampler2D gobo_tex : repeat_enable, filter_linear_mipmap;
#if LQ >= 1
float branch(vec2 p, float w, float t){ vec2 q = p*vec2(0.00062,0.00070)+vec2(p.y*0.00018,0.0); q.x += w*0.016+0.0045*sin(t*0.9+p.y*0.004)+0.0022*sin(t*2.3+p.x*0.006); float a = texture(gobo_tex,q).r; float b = texture(gobo_tex,q*0.55+vec2(0.31+w*0.010,0.2)).r; return clamp(a*0.75+b*0.55,0.0,1.0)*gobo; }
#else
float branch(vec2 p, float w, float t){ return clamp(texture(gobo_tex,p*vec2(0.00062,0.00070)+vec2(p.y*0.00018+w*0.016,0.0)).r*1.05+0.10,0.0,1.0)*gobo; }
#endif
varying vec3 alb;
varying float wk;
varying vec2 wpos;
float band(float x, float n){ float f = x*n; float i = floor(f); return (i + smoothstep(0.38,0.62,fract(f)))/n; }
void vertex(){ wpos = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; VERTEX.x += (camx-VERTEX.x)*(COLOR.g-0.5); }
void fragment(){
	vec4 c = texture(tex, UV); vec4 nm = texture(nrm, UV);
	NORMAL_MAP = nm.rgb;
	vec3 n; n.xy = nm.rg*2.0-1.0; n.z = sqrt(max(0.0,1.0-dot(n.xy,n.xy)));
	float macro = 0.78+0.44*texture(noise_tex, wpos*0.0007).r;
	float gr = dot(c.rgb,vec3(0.3,0.6,0.1)); c.rgb = mix(c.rgb,vec3(gr)*vec3(0.80,0.92,1.12),0.45);
	float pu = texture(noise_tex, wpos*vec2(0.0011,0.0046)+vec2(0.17,0.0)).r*0.7+texture(noise_tex, wpos*vec2(0.0037,0.013)).g*0.3; wk = smoothstep(0.52,0.62,pu)*COLOR.b*smoothstep(0.0,0.5,wet+0.35);
	alb = c.rgb*COLOR.r*macro*mix(1.0,0.42,wk); float br = branch(wpos,wind,TIME);
	float nl = max(0.0, dot(n, normalize(vec3(moon_dir,0.35)))); nl = pow(nl,1.2);
	vec3 col = alb*(amb.rgb*(0.45+0.75*(n.y*0.5+0.5))*(1.0-0.35*br) + moon.rgb*nl*0.62*(1.0-0.85*br));
	col += moon.rgb*pow(nl,10.0)*0.07*wet*COLOR.r;
	vec2 rp = vec2(wpos.x*0.0024-camx*0.0009, wpos.y*0.020)+nm.rg*0.05; float sh = texture(noise_tex, rp+vec2(TIME*0.006,TIME*0.010)).r; // puddles hold the red moon
	col += wk*(moon.rgb*(0.10+0.85*pow(smoothstep(0.45,0.80,sh),2.0))*(1.0-0.6*br)+amb.rgb*0.16);
	float e = COLOR.a; float ns = texture(noise_tex, wpos*0.006).g*0.6+texture(noise_tex, wpos*0.021).r*0.4;
	float a = smoothstep(0.0,0.05, e*1.6 - ns);
	COLOR = vec4(col, c.a*(e >= 0.99 ? 1.0 : a));
}
void light(){
	vec3 L = normalize(vec3(LIGHT_DIRECTION.xy, max(LIGHT_DIRECTION.z,0.20)*0.8)); vec3 N = normalize(vec3(NORMAL.xy*1.45,NORMAL.z));
	float nl = pow(max(0.0,dot(N,L)),1.2); float sp = pow(max(0.0,dot(N,normalize(L+vec3(0.0,0.0,1.0)))),30.0)*wet;
	LIGHT = vec4(LIGHT_COLOR.rgb*LIGHT_ENERGY*(alb*(0.05+0.80*nl)+sp*(0.05+0.42*wk)), LIGHT_COLOR.a);
}
