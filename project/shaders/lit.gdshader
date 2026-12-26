shader_type canvas_item;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
#include "res://shaders/air.gdshaderinc"
global uniform vec4 amb : source_color;
global uniform vec4 moon : source_color;
global uniform vec2 moon_dir;
uniform float sway = 0.0;
uniform float gain = 1.0;
uniform vec4 flash : source_color = vec4(1.0,1.0,1.0,0.0);
uniform float dissolve = 0.0;
uniform vec4 edge : source_color = vec4(0.6,0.8,1.0,1.0);
uniform float cloth = 0.0;
uniform float use_nrm = 1.0;
uniform float wet = 0.0;
uniform float relief = 1.35;
uniform float ink = 0.0;
uniform float topf = 0.0;
uniform float cel = 0.0;
uniform float rimk = 0.0;
uniform vec4 rimc : source_color = vec4(0.58,0.80,1.0,1.0);
uniform float own = 0.0;
uniform vec3 cut = vec3(0.0);   // a line through the drawing (normal, distance): what lies beyond it belongs to the other half
uniform float cut_on = 0.0;
uniform vec4 dress = vec4(0.0); // rgb: colour of the cloth, a: how much it replaces the blue coat
global uniform vec3 lan;
global uniform float gobo;
global uniform sampler2D gobo_tex : repeat_enable, filter_linear_mipmap;
#if LQ >= 1
float branch(vec2 p, float w, float t){ vec2 q = p*vec2(0.00062,0.00070)+vec2(p.y*0.00018,0.0); q.x += w*0.016+0.0045*sin(t*0.9+p.y*0.004)+0.0022*sin(t*2.3+p.x*0.006); float a = texture(gobo_tex,q).r; float b = texture(gobo_tex,q*0.55+vec2(0.31+w*0.010,0.2)).r; return clamp(a*0.75+b*0.55,0.0,1.0)*gobo; }
#else
float branch(vec2 p, float w, float t){ return clamp(texture(gobo_tex,p*vec2(0.00062,0.00070)+vec2(p.y*0.00018+w*0.016,0.0)).r*1.05+0.10,0.0,1.0)*gobo; }
#endif
varying float fx;
varying vec3 alb;
varying vec2 wpos;
varying vec2 lpos;
float band(float x, float n){ float f = x*n; float i = floor(f); return (i + smoothstep(0.38,0.62,fract(f)))/n; }
void vertex(){ fx = sign(MODEL_MATRIX[0][0]+0.00001); wpos=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; lpos=VERTEX; }
void fragment(){
	vec2 uv = UV; float h = 1.0-uv.y;
	if (sway != 0.0) uv.x -= fx*(sway*h*h*(wind*0.7+0.25*sin(TIME*1.1+wpos.x*0.01+h*3.0)) + sway*0.10*h*sin(TIME*3.1+uv.x*23.0+h*13.0)*(0.4+abs(wind)));
	vec4 c = texture(TEXTURE, uv);
	vec3 n = vec3(0.0,0.0,1.0);
	if (use_nrm > 0.5) { vec4 nm = texture(NORMAL_TEXTURE, uv); NORMAL_MAP = nm.rgb; n.xy = nm.rg*2.0-1.0; n.z = sqrt(max(0.0,1.0-dot(n.xy,n.xy))); n.x *= fx; }
	else { NORMAL_MAP = vec3(0.5,0.5,1.0); }
	vec4 vc = COLOR;
	float line = 0.0; float oa = c.a;
	if (ink > 0.0) {
		vec2 px = TEXTURE_PIXEL_SIZE*ink; float m = 0.0;
		m = max(max(texture(TEXTURE,uv+vec2(px.x,0.0)).a, texture(TEXTURE,uv-vec2(px.x,0.0)).a), max(texture(TEXTURE,uv+vec2(0.0,px.y)).a, texture(TEXTURE,uv-vec2(0.0,px.y)).a));
		float o = smoothstep(0.35,0.75,m)*(1.0-smoothstep(0.35,0.85,c.a)); 
		vec2 nx = texture(NORMAL_TEXTURE,uv+vec2(px.x*0.8,0.0)).rg-texture(NORMAL_TEXTURE,uv-vec2(px.x*0.8,0.0)).rg; vec2 ny = texture(NORMAL_TEXTURE,uv+vec2(0.0,px.y*0.8)).rg-texture(NORMAL_TEXTURE,uv-vec2(0.0,px.y*0.8)).rg;
		line = smoothstep(0.42,0.95,length(nx)+length(ny))*0.80*smoothstep(0.6,0.95,c.a); oa = max(c.a, o); c.rgb = mix(c.rgb, vec3(0.012,0.006,0.012), max(o, line)); line = max(line,o);
	}
	if (dress.a > 0.0) { float dl = dot(c.rgb,vec3(0.3,0.5,0.2)); float dm = smoothstep(0.015,0.07,c.b-c.r)*smoothstep(0.50,0.36,dl)*dress.a; c.rgb = mix(c.rgb,dress.rgb*(0.20+dl*2.3),dm); }
	float shine = 0.0; if (cel > 0.5 && use_nrm > 0.5) shine = smoothstep(0.25,0.85,1.0-texture(NORMAL_TEXTURE,uv).b);
	alb = c.rgb*gain*vc.rgb;
	float nl = max(0.0, dot(n, normalize(vec3(moon_dir, 0.35)))); nl = mix(nl, band(nl,3.0), cel);
	vec3 rn = normalize(vec3(n.xy*relief,n.z)); nl = pow(max(0.0,dot(rn,normalize(vec3(moon_dir,0.42)))),1.25);
	if (cel > 0.5) nl = 0.26+0.50*smoothstep(0.34,0.40,nl)+0.26*smoothstep(0.80,0.84,nl); // hard steps, like a printed page
	float cav = smoothstep(0.30,0.97,n.z); // grooves, joints and turned-away faces sit in their own shade
	float up = rn.y*0.5+0.5; up = mix(up, band(up,3.0), cel*0.7);
	float br = branch(wpos,wind,TIME); vec2 ld = land_at(wpos); float ms = mix(0.42,1.12,ld.x); vec3 col = alb*(amb.rgb*(0.26+0.86*up)*mix(0.46,1.06,cav)*(1.0-0.30*br) + moon.rgb*nl*0.95*(1.0-0.80*br)*ms); // ms: the shadow of the roofs
	if (ink > 0.0) { float rl = smoothstep(0.52,0.60, dot(n.xy, normalize(moon_dir)))*smoothstep(0.75,0.45,n.z); col += moon.rgb*rl*(0.35+0.5*alb)*(1.0-line); float hl = smoothstep(0.90,0.94,dot(n,normalize(vec3(moon_dir,0.9)))); col += (moon.rgb*0.5+amb.rgb*0.6)*hl*0.22*(1.0-line); }
	if (cel > 0.5) { float rl = smoothstep(0.50,0.56,dot(n.xy,normalize(moon_dir)))*smoothstep(0.62,0.50,n.z)*smoothstep(0.06,0.14,max(c.r,max(c.g,c.b))); col += (moon.rgb*0.55+rimc.rgb*0.25)*rl*(0.30+0.9*alb); }
	else { // moonlight glancing off varnish, slate and wet stone: strongest where the surface is smooth and pale edges face the light
	float g = dot(c.rgb,vec3(0.3,0.5,0.2)); float hv = pow(max(0.0,dot(rn,normalize(vec3(moon_dir,1.15)))),26.0); float rough = clamp(1.15-g*1.6,0.25,1.0); col += (moon.rgb*0.55+amb.rgb*0.35)*hv*(0.10+0.34*g)*rough*wet; }
	col += alb*own;
	if (rimk > 0.0) {
		vec2 px = TEXTURE_PIXEL_SIZE*3.2; vec2 md = normalize(vec2(moon_dir.x*fx,-moon_dir.y)); // cold moon edge, thin and exact
		float e1 = c.a-texture(TEXTURE,uv+md*px).a; float e2 = c.a-texture(TEXTURE,uv+vec2(-md.x,md.y*0.6)*px).a;
		col += rimc.rgb*1.1*rimk*(smoothstep(0.25,0.8,e1)*0.85+smoothstep(0.35,0.9,e2)*0.34);
		vec2 ld = lan.xy-wpos; float dl = length(ld); float lnn = max(0.0,dot(n,normalize(vec3(ld.x,-ld.y,46.0)))); col += alb*vec3(0.85,0.40,0.16)*rimk*lan.z*exp(-dl*dl/9000.0)*(cel > 0.5 ? 0.10+0.34*smoothstep(0.52,0.58,lnn) : 0.35+0.9*lnn);
	}
	col = mix(col, c.rgb*1.35, shine);
	col = mix(col, flash.rgb, flash.a);
	float a = oa*vc.a;
	if (topf > 0.0) a *= smoothstep(0.0,topf,UV.y);
	if (dissolve > 0.0) {
		float ns = texture(noise_tex, wpos*0.0045+vec2(0.0,-TIME*0.08)).r*0.75 + texture(noise_tex, wpos*0.016).g*0.25;
		float d = ns - dissolve*1.15 + 0.08;
		a *= smoothstep(0.0, 0.02, d);
		col = mix(col, vec3(0.010,0.008,0.012), smoothstep(0.26,0.09,d)*0.9*clamp(dissolve*6.0,0.0,1.0)); // charred before it burns
		col += (edge.rgb*smoothstep(0.10,0.02,d)*1.7+vec3(1.0,0.80,0.45)*smoothstep(0.030,0.0,d)*1.6)*clamp(dissolve*8.0,0.0,1.0);
	}
	if (cut_on > 0.5) {
		float cd = cut.z-dot(lpos,cut.xy)+(texture(noise_tex,lpos*0.006).r-0.5)*26.0;
		a *= smoothstep(0.0,2.0,cd);
		col += (edge.rgb*1.6*smoothstep(13.0,0.0,cd)+vec3(1.0,0.86,0.6)*smoothstep(4.0,0.0,cd))*step(0.02,a);
	}
	COLOR = vec4(col, a);
}
#if LQ >= 1
void light(){
	// lamps rake across the surface: low light, long relief, a tight highlight
	vec3 L = normalize(vec3(LIGHT_DIRECTION.xy, max(LIGHT_DIRECTION.z,0.22)*0.85)); vec3 N = normalize(vec3(NORMAL.xy*relief,NORMAL.z));
	float nl = max(0.0,dot(N,L)); float d = pow(nl,1.15); float cav = smoothstep(0.30,0.95,NORMAL.z); if (cel > 0.5) { d = 0.05+0.17*smoothstep(0.34,0.40,nl)+0.20*smoothstep(0.80,0.85,nl); cav = 0.0; }
	float sp = pow(max(0.0,dot(N,normalize(L+vec3(0.0,0.0,1.0)))),34.0)*0.55*min(wet,1.4);
	LIGHT = vec4(LIGHT_COLOR.rgb*LIGHT_ENERGY*(alb*(0.07*cav+1.22*d)+sp*(0.10+0.35*dot(alb,vec3(0.4)))), LIGHT_COLOR.a);
}
#else
void light(){
	float nl = max(0.0,dot(normalize(vec3(NORMAL.xy*relief,NORMAL.z)),normalize(vec3(LIGHT_DIRECTION.xy,0.45))));
	LIGHT = vec4(LIGHT_COLOR.rgb*LIGHT_ENERGY*alb*(cel > 0.5 ? 0.05+0.32*smoothstep(0.34,0.84,nl) : 0.05+1.20*nl), LIGHT_COLOR.a);
}
#endif
