shader_type canvas_item;
// the ends of the scarf: heavy wool, worn thin at the rim. Light comes through it where it turns its edge to us
global uniform vec4 amb : source_color;
global uniform vec4 moon : source_color;
global uniform vec2 moon_dir;
global uniform vec3 lan;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float fade = 1.0;
uniform vec4 wool : source_color = vec4(0.46,0.050,0.066,1.0);
varying vec4 d; varying vec2 wpos; varying vec3 alb;
void vertex(){ d = COLOR; wpos = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; }
void fragment(){
	float x = UV.x*2.0-1.0; float u = d.g; float tw = d.r; vec2 nr = normalize(d.ba*2.0-1.0+vec2(0.0001)); nr.y = -nr.y;
	float n1 = texture(noise_tex,vec2(UV.x*0.21,UV.y*0.33)).r; float n2 = texture(noise_tex,vec2(UV.x*0.9+0.3,UV.y*1.7)).g;
	float fold = sin(x*4.6+UV.y*3.1+n1*3.0)*0.34+x*0.62; vec3 n = normalize(vec3(nr*fold,0.72)); NORMAL_MAP = vec3(n.xy*0.5+0.5,1.0);
	vec3 c = wool.rgb*(0.62+0.55*n1+0.22*(n2-0.5))*(0.62+0.48*tw)*mix(1.0,0.62,smoothstep(0.55,1.0,u)); alb = c;
	float w = clamp((dot(n,normalize(vec3(moon_dir,0.42)))+0.45)/1.45,0.0,1.0); w *= w;
	vec3 col = c*(amb.rgb*(0.30+0.55*(n.y*0.5+0.5))+moon.rgb*w*0.95);
	float rim = smoothstep(0.45,1.0,abs(x)); float to = max(0.0,dot(normalize(nr*sign(x)+vec2(0.0001)),normalize(moon_dir))); col += (moon.rgb*0.40+wool.rgb*0.35)*rim*to*to*0.55;
	col += wool.rgb*vec3(1.0,0.35,0.30)*moon.rgb*(1.0-tw)*0.30;                              // seen from the side it glows through
	vec2 l = lan.xy-wpos; col += c*vec3(1.0,0.52,0.24)*lan.z*exp(-dot(l,l)/15000.0)*0.75;
	float a = smoothstep(1.02,0.80,abs(x)+(n2-0.5)*0.36)*smoothstep(0.0,0.05,1.0-u-max(0.0,n2-0.42)*0.16);
	COLOR = vec4(col,a*fade);
}
void light(){
	vec3 L = normalize(vec3(LIGHT_DIRECTION.xy,max(LIGHT_DIRECTION.z,0.22))); float w = clamp((dot(NORMAL,L)+0.45)/1.45,0.0,1.0); vec3 e = LIGHT_COLOR.rgb*LIGHT_ENERGY; e = e/(1.0+0.55*max(e.r,max(e.g,e.b)));
	LIGHT = vec4(e*alb*(0.10+0.60*w*w),LIGHT_COLOR.a);
}
