shader_type canvas_item;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
// the people of the game. Soft bodies: light wraps round them and shines through the thin places; the outline is not a line but light, and it moves with the moon and the lamp
global uniform float wind;
global uniform vec4 amb : source_color;
global uniform vec4 moon : source_color;
global uniform vec2 moon_dir;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
global uniform vec3 lan;
global uniform float gobo;
global uniform sampler2D gobo_tex : repeat_enable, filter_linear_mipmap;
uniform float gain = 1.0;
uniform vec4 flash : source_color = vec4(1.0,1.0,1.0,0.0);
uniform float dissolve = 0.0;
uniform vec4 edge : source_color = vec4(0.6,0.8,1.0,1.0);
uniform float relief = 1.0;
uniform float cel = 1.0;
uniform float rimk = 1.0;
uniform vec4 rimc : source_color = vec4(0.58,0.80,1.0,1.0);
uniform float own = 0.0;
uniform float use_nrm = 1.0;
uniform float halo = 1.0;      // the light that stands round the body
uniform vec3 cut = vec3(0.0);  // a line through the drawing (normal, distance): what lies beyond it belongs to the other half
uniform float cut_on = 0.0;
uniform vec4 dress = vec4(0.0);
varying float fx; varying vec3 alb; varying vec2 wpos; varying vec2 lpos; varying float solid;
float branch(vec2 p, float w, float t){ vec2 q = p*vec2(0.00062,0.00070)+vec2(p.y*0.00018,0.0); q.x += w*0.016+0.0045*sin(t*0.9+p.y*0.004)+0.0022*sin(t*2.3+p.x*0.006); float a = texture(gobo_tex,q).r; float b = texture(gobo_tex,q*0.55+vec2(0.31+w*0.010,0.2)).r; return clamp(a*0.75+b*0.55,0.0,1.0)*gobo; }
float steps(float x, float n){ float f = x*n; float i = floor(f); return (i+smoothstep(0.25,0.75,fract(f)))/n; }
void vertex(){ fx = sign(MODEL_MATRIX[0][0]+0.00001); wpos = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; lpos = VERTEX; }
void fragment(){
	vec2 uv = UV; vec2 px = TEXTURE_PIXEL_SIZE; vec4 c = texture(TEXTURE,uv); vec4 nm = texture(NORMAL_TEXTURE,uv);
	vec3 n = vec3(nm.rg*2.0-1.0,0.0); n.z = sqrt(max(0.0,1.0-dot(n.xy,n.xy))); n.x *= fx; NORMAL_MAP = vec3(nm.rg,1.0);
	if (use_nrm < 0.5) { n = vec3(0.0,0.0,1.0); NORMAL_MAP = vec3(0.5,0.5,1.0); }
	float shine = use_nrm > 0.5 ? smoothstep(0.20,0.80,1.0-nm.b) : 0.0; solid = c.a;
	if (dress.a > 0.0) { float dl = dot(c.rgb,vec3(0.3,0.5,0.2)); float dm = smoothstep(0.015,0.07,c.b-c.r)*smoothstep(0.50,0.36,dl)*dress.a; c.rgb = mix(c.rgb,dress.rgb*(0.20+dl*2.3),dm); }
	alb = c.rgb*gain*COLOR.rgb;
	vec2 md = normalize(moon_dir+vec2(0.0001)); vec3 rn = normalize(vec3(n.xy*relief,n.z));
	float w = clamp((dot(rn,normalize(vec3(moon_dir,0.42)))+0.42)/1.42,0.0,1.0); w = w*w*(3.0-2.0*w); float s = mix(w,steps(w,4.0),0.30);
	float up = rn.y*0.5+0.5; float br = branch(wpos,wind,TIME);
	vec3 col = alb*(amb.rgb*(0.20+0.72*up)*(1.0-0.25*br)+moon.rgb*s*0.86*(1.0-0.75*br));
	col += alb*vec3(0.34,0.10,0.20)*exp(-pow((w-0.30)/0.17,2.0))*(0.35+0.5*dot(moon.rgb,vec3(0.33)));   // where light ends, the body glows a little from within
	float fr = 1.0-n.z; fr = fr*fr; float dm2 = max(0.0,dot(n.xy,md)); float dark = smoothstep(0.02,0.12,max(c.r,max(c.g,c.b)));
	col += (moon.rgb*0.60+rimc.rgb*0.30)*rimk*fr*(0.10+1.55*dm2*dm2)*(0.25+0.75*dark)*(1.0-0.6*br);
	vec2 ld = lan.xy-wpos; float dl2 = length(ld); vec2 ln = vec2(ld.x,-ld.y)/max(dl2,1.0); float lf = lan.z*exp(-dl2*dl2/15000.0);
	col += (alb*0.55+vec3(0.05,0.03,0.02)*dark)*vec3(1.0,0.52,0.22)*lf*(0.18+0.9*max(0.0,dot(n.xy,ln))+1.3*fr*max(0.0,dot(n.xy,ln)));
	col += alb*own;
	col = col/(1.0+max(col-0.62,0.0)*0.9);    // no lamp burns the drawing away
	float foot = smoothstep(-70.0,6.0,lpos.y); col = mix(col,amb.rgb*0.16+alb*0.10,0.34*foot*cel);
	col = mix(col,c.rgb*1.45,shine);
	col = mix(col,flash.rgb,flash.a);
	float a = c.a;
	if (halo > 0.0 && c.a < 0.98) {
		// a thin body of light outside the body. Bright toward the moon, warm toward the lamp, almost nothing in the dark
		vec2 g = vec2(0.0); float m = 0.0;
#if LQ >= 2
		for (int i = 0; i < 8; i++) { float an = float(i)*0.7854; vec2 d = vec2(cos(an),sin(an)); float v = texture(TEXTURE,uv+d*px*3.0).a*0.62+texture(TEXTURE,uv+d*px*7.0).a*0.38; g -= d*v; m += v; }
		m /= 8.0;
#else
		for (int i = 0; i < 4; i++) { float an = float(i)*1.5708+0.7854; vec2 d = vec2(cos(an),sin(an)); float v = texture(TEXTURE,uv+d*px*5.0).a; g -= d*v; m += v; }
		m /= 4.0;
#endif
		 vec2 o = normalize(g+vec2(0.0001)); o = vec2(o.x*fx,-o.y); float tm = max(0.0,dot(o,md)); float tl = max(0.0,dot(o,ln))*clamp(lf,0.0,1.0);
		vec3 hc = moon.rgb*(0.10+0.95*tm*tm)+rimc.rgb*0.10+vec3(1.0,0.56,0.26)*tl*0.9; float ha = smoothstep(0.0,0.62,m)*(0.10+0.42*tm*tm+0.45*tl)*halo*rimk;
		float k = ha*(1.0-c.a); col = (col*c.a+hc*k)/max(c.a+k,0.001); a = c.a+k;
	}
	a *= COLOR.a;
	if (dissolve > 0.0) {
		float ns = texture(noise_tex,wpos*0.0045+vec2(0.0,-TIME*0.08)).r*0.75+texture(noise_tex,wpos*0.016).g*0.25; float d = ns-dissolve*1.15+0.08; a *= smoothstep(0.0,0.02,d);
		col = mix(col,vec3(0.010,0.008,0.012),smoothstep(0.26,0.09,d)*0.9*clamp(dissolve*6.0,0.0,1.0));
		col += (edge.rgb*smoothstep(0.10,0.02,d)*1.7+vec3(1.0,0.80,0.45)*smoothstep(0.030,0.0,d)*1.6)*clamp(dissolve*8.0,0.0,1.0);
	}
	if (cut_on > 0.5) { float cd = cut.z-dot(lpos,cut.xy)+(texture(noise_tex,lpos*0.006).r-0.5)*26.0; a *= smoothstep(0.0,2.0,cd); col += (edge.rgb*1.6*smoothstep(13.0,0.0,cd)+vec3(1.0,0.86,0.6)*smoothstep(4.0,0.0,cd))*step(0.02,a); }
	COLOR = vec4(col,a);
}
void light(){
	vec3 L = normalize(vec3(LIGHT_DIRECTION.xy,max(LIGHT_DIRECTION.z,0.22)*0.9)); vec3 N = normalize(vec3(NORMAL.xy*relief,NORMAL.z)); float d = clamp((dot(N,L)+0.30)/1.30,0.0,1.0); d = mix(d*d,steps(d*d,4.0),0.25); float fr = 1.0-N.z; fr = fr*fr*max(0.0,dot(N.xy,L.xy));
	vec3 e = LIGHT_COLOR.rgb*LIGHT_ENERGY; e = e/(1.0+0.55*max(e.r,max(e.g,e.b))); LIGHT = vec4(e*(alb*(0.05+0.62*d)+(alb*0.6+0.04)*fr*1.3)*solid,LIGHT_COLOR.a);
}
