shader_type canvas_item;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
// everything that is built or grows: stone, wood, trees. Figures use lit.gdshader
#include "res://shaders/air.gdshaderinc"
global uniform vec4 amb : source_color;
global uniform vec4 moon : source_color;
global uniform vec2 moon_dir;
global uniform vec3 lan;
global uniform float camx;
global uniform float gobo;
global uniform sampler2D gobo_tex : repeat_enable, filter_linear_mipmap;
uniform float sway = 0.0;
uniform float gain = 1.0;
uniform vec4 flash : source_color = vec4(1.0,1.0,1.0,0.0);
uniform float dissolve = 0.0;
uniform vec4 edge : source_color = vec4(0.6,0.8,1.0,1.0);
uniform float use_nrm = 1.0;
uniform float wet = 0.0;
uniform float relief = 1.45;
uniform float topf = 0.0;
uniform float rimk = 0.0;
uniform vec4 rimc : source_color = vec4(0.58,0.80,1.0,1.0);
uniform float own = 0.0;
uniform float aged = 1.0;   // 0 for things that move about
uniform float bury = 0.0;   // how much of it is under the earth, as a part of its height
uniform vec3 deep = vec3(0.0); // a thing with a body: x where the eye stood when it was drawn (world units beside its foot), y how far it stood in metres, z how much of the turn is shown
uniform float haze = 0.0;   // how much air lies between it and the lens
varying float fx;
varying vec3 alb;
varying float back;   // how far behind the front of the thing this point lies, in metres
varying vec2 wpos;
varying vec2 lpos;
varying flat float turn;     // what the walls behind the front have to slide by, in uv
varying flat vec4 inst;     // seed, scale to world, wind that reaches it, height of the drawing in world units
float branch(vec2 p, float w){ if (gobo < 0.01) return 0.0; vec2 q = p*vec2(0.00062,0.00070)+vec2(p.y*0.00018,0.0); float t = TIME; q += vec2(w*0.026+0.0085*sin(t*0.9+p.y*0.004)*(0.5+abs(w))+0.0040*sin(t*2.3+p.x*0.006),0.0050*sin(t*1.3+p.x*0.003)*(0.4+abs(w))); float a = texture(gobo_tex,q).r; 
#if LQ >= 3
	float b = texture(gobo_tex,q*0.55+vec2(0.31+w*0.010,0.2)).r;
#else
	float b = a*0.5;
#endif
	return clamp(a*0.75+b*0.55,0.0,1.0)*gobo; }
void vertex(){
	fx = sign(MODEL_MATRIX[0][0]+0.00001); lpos = VERTEX; vec2 o = MODEL_MATRIX[3].xy; float sc = max(0.001,length(MODEL_MATRIX[1].xy)); vec2 px = TEXTURE_PIXEL_SIZE;
	inst = vec4(fract(o.x*0.0137+o.y*0.0071)*7.0, sc, 0.0, sc/max(px.y,1e-5));
	turn = deep.z > 0.0 ? (camx-o.x-deep.x)*deep.z*fx/sc*px.x : 0.0;
	if (sway > 0.0) { // room for the twigs to swing past the edge of the picture
		vec2 m = min(vec2(46.0/sc),0.16/px); vec2 s = sign(UV-0.5); VERTEX += s*m; UV += s*m*px; lpos = VERTEX;
		inst.z = wind*(0.42+1.15*gust_at(o.x));
	}
	wpos = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy;
}
void fragment(){
	vec2 uv = UV; float cutout = 1.0;
	if (sway > 0.0) { uv -= blown(uv,lpos,inst.y,inst.w,inst.x,inst.z,sway,fx)/inst.y*TEXTURE_PIXEL_SIZE; vec2 q = step(vec2(0.0),uv)*step(uv,vec2(1.0)); cutout = q.x*q.y; }
#if LQ >= 1
	if (deep.z > 0.0) { // she walks past, and the flank opens or closes: every point slides by how far behind the front it lies
		vec2 s0 = uv; for (int i = 0; i < 3; i++) { float dp = max(0.0,(textureLod(NORMAL_TEXTURE,s0,1.0).b-0.125)*8.0); s0.x = uv.x-turn*dp/(deep.y+dp); }
		uv = s0;
	}
#endif
	vec4 c = texture(TEXTURE, uv); c.a *= cutout;
	vec3 n = vec3(0.0,0.0,1.0); back = 0.0;
	if (use_nrm > 0.5) { vec4 nm = texture(NORMAL_TEXTURE, uv); if (deep.z > 0.0) back = max(0.0,(nm.b-0.125)*8.0); NORMAL_MAP = nm.rgb; n.xy = nm.rg*2.0-1.0; n.z = sqrt(max(0.0,1.0-dot(n.xy,n.xy))); n.x *= fx; }
	else { NORMAL_MAP = vec3(0.5,0.5,1.0); }
	vec4 vc = COLOR; alb = c.rgb*gain*vc.rgb;
#if LQ >= 2
	if (sway <= 0.0 && aged > 0.0) { // water has run down it, damp and moss have eaten into it, and never twice in the same place
		float a1 = texture(noise_tex,wpos*0.00093+0.21).r, a2 = texture(noise_tex,wpos*vec2(0.0068,0.00085)).g, a3 = LQ >= 3 ? texture(noise_tex,wpos*0.0052+0.4).b : 0.5;
		alb *= mix(1.0,0.50+0.98*(a1*0.55+a2*0.45),aged); float ms_ = smoothstep(0.50,0.72,a1*0.30+a3*0.45+(1.0-a2)*0.25)*aged*0.55; alb = mix(alb,dot(alb,vec3(0.4))*vec3(0.62,0.80,0.52),ms_);
	}
#endif
	vec2 ld = land_at(wpos); float ms = mix(0.30,1.12,ld.x); float up_ = ld.y-wpos.y;
	vec3 rn = normalize(vec3(n.xy*relief,n.z)); float nl = pow(max(0.0,dot(rn,normalize(vec3(moon_dir,0.42)))),1.25);
	float cav = smoothstep(0.30,0.97,n.z); float up = rn.y*0.5+0.5;
	float br = branch(wpos,wind); vec3 col = alb*(amb.rgb*(0.26+0.86*up)*mix(0.46,1.06,cav)*(1.0-0.30*br)*mix(0.86,1.04,ld.x) + moon.rgb*nl*(1.0-0.80*br)*ms);
	// moonlight glancing off varnish, slate and wet stone
	float g = dot(c.rgb,vec3(0.3,0.5,0.2)); float hv = pow(max(0.0,dot(rn,normalize(vec3(moon_dir,1.15)))),26.0); float rough = clamp(1.15-g*1.6,0.25,1.0); col += (moon.rgb*0.55+amb.rgb*0.35)*hv*(0.10+0.34*g)*rough*wet*ms;
	col += alb*own;
	if (rimk > 0.0) {
		vec2 px = TEXTURE_PIXEL_SIZE*3.2; vec2 md = normalize(vec2(moon_dir.x*fx,-moon_dir.y));
		float e1 = c.a-texture(TEXTURE,uv+md*px).a; float e2 = c.a-texture(TEXTURE,uv+vec2(-md.x,md.y*0.6)*px).a;
		col += rimc.rgb*0.8*rimk*(smoothstep(0.25,0.8,e1)*0.85+smoothstep(0.35,0.9,e2)*0.34);
		vec2 l2 = lan.xy-wpos; float dl = length(l2); float lnn = max(0.0,dot(n,normalize(vec3(l2.x,-l2.y,46.0)))); col += alb*vec3(0.85,0.40,0.16)*rimk*lan.z*exp(-dl*dl/9000.0)*(0.35+0.9*lnn);
	}
	// air: it lies on the ground, breathes, and thickens with distance
	if (land_o.z > 0.5) { float br2 = LQ >= 3 ? texture(noise_tex,vec2(wpos.x*0.0011+TIME*0.012,wpos.y*0.0017-TIME*0.004)).g : 0.5; float f = clamp((exp(-max(0.0,up_-10.0)/(90.0+130.0*br2))*(0.25+haze*1.3)+haze+back*0.030)*(0.55+0.9*br2)*air_at(wpos.x),0.0,0.85)*hazec.a; col = mix(col,hazec.rgb*(0.75+0.5*ld.x),f); }
	col = mix(col, flash.rgb, flash.a);
	float a = c.a*vc.a;
	if (bury > 0.0) { // earth lies against it along a ragged line, and it is damp and dark down there
		float hh = -lpos.y*inst.y-inst.w*bury*0.86; float rg = texture(noise_tex,wpos*vec2(0.021,0.009)).r*0.6+texture(noise_tex,wpos*vec2(0.083,0.05)).g*0.4-0.5;
		a *= smoothstep(0.0,5.0,hh+rg*22.0); col *= mix(0.22,1.0,smoothstep(0.0,34.0,hh+rg*16.0));
	}
	if (topf > 0.0) a *= smoothstep(0.0,topf,uv.y);
	if (dissolve > 0.0) {
		float ns = texture(noise_tex, wpos*0.0045+vec2(0.0,-TIME*0.08)).r*0.75 + texture(noise_tex, wpos*0.016).g*0.25;
		float d = ns - dissolve*1.15 + 0.08; a *= smoothstep(0.0, 0.02, d);
		col = mix(col, vec3(0.010,0.008,0.012), smoothstep(0.26,0.09,d)*0.9*clamp(dissolve*6.0,0.0,1.0));
		col += (edge.rgb*smoothstep(0.10,0.02,d)*1.7+vec3(1.0,0.80,0.45)*smoothstep(0.030,0.0,d)*1.6)*clamp(dissolve*8.0,0.0,1.0);
	}
	COLOR = vec4(col, a);
}
void light(){
	// lamps rake across the surface: low light, long relief, a tight highlight
	vec3 L = normalize(vec3(LIGHT_DIRECTION.xy, max(LIGHT_DIRECTION.z,0.22)*0.85)); vec3 N = normalize(vec3(NORMAL.xy*relief,NORMAL.z));
	float nl = max(0.0,dot(N,L)); float d = pow(nl,1.15); float cav = smoothstep(0.30,0.95,NORMAL.z);
	float sp = pow(max(0.0,dot(N,normalize(L+vec3(0.0,0.0,1.0)))),34.0)*0.55*min(wet,1.4);
	d *= 1.0/(1.0+back*0.42);   // light comes to the front first and only a part of it gets round the corner
	LIGHT = vec4(LIGHT_COLOR.rgb*LIGHT_ENERGY*(alb*(0.07*cav+1.22*d)+sp*(0.10+0.35*dot(alb,vec3(0.4)))), LIGHT_COLOR.a);
}
