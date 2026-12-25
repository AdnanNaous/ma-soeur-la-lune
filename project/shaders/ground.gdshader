shader_type canvas_item;
global uniform float wind;
global uniform float camx;
global uniform vec4 amb : source_color;
global uniform vec4 moon : source_color;
global uniform vec2 moon_dir;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D nrm : repeat_enable, filter_linear_mipmap;
uniform float wet = 0.0;
uniform float expo = 1.0;
global uniform float gobo;
global uniform sampler2D gobo_tex : repeat_enable, filter_linear_mipmap;
float branch(vec2 p, float w, float t){ vec2 q = p*vec2(0.00062,0.00070)+vec2(p.y*0.00018,0.0); q.x += w*0.016+0.0045*sin(t*0.9+p.y*0.004)+0.0022*sin(t*2.3+p.x*0.006); float a = texture(gobo_tex,q).r; float b = texture(gobo_tex,q*0.55+vec2(0.31+w*0.010,0.2)).r; return smoothstep(0.10,0.95,a*0.70+b*0.45)*gobo; }
varying vec3 alb;
varying vec2 wpos;
float band(float x, float n){ float f = x*n; float i = floor(f); return (i + smoothstep(0.38,0.62,fract(f)))/n; }
void vertex(){ wpos = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; VERTEX.x += (camx-VERTEX.x)*(COLOR.g-0.5); }
void fragment(){
	vec4 c = texture(tex, UV); vec4 nm = texture(nrm, UV);
	NORMAL_MAP = nm.rgb;
	vec3 n; n.xy = nm.rg*2.0-1.0; n.z = sqrt(max(0.0,1.0-dot(n.xy,n.xy)));
	float macro = 0.78+0.44*texture(noise_tex, wpos*0.0007).r;
	alb = c.rgb*COLOR.r*COLOR.r*macro*expo; float br = branch(wpos,wind,TIME);
	float nl = max(0.0, dot(n, normalize(vec3(moon_dir,0.35)))); nl = mix(nl, band(nl,3.0), 0.6);
	vec3 col = alb*(amb.rgb*(0.45+0.75*(n.y*0.5+0.5))*(1.0-0.35*br) + moon.rgb*nl*0.62*(1.0-0.85*br));
	col += moon.rgb*pow(nl,10.0)*0.07*wet*COLOR.r;
	float pud = smoothstep(0.56,0.70,texture(noise_tex, wpos*vec2(0.0016,0.0052)).b)*step(0.99,COLOR.r)*wet; float gl = texture(noise_tex, vec2(wpos.x*0.004+TIME*0.006, wpos.y*0.03)).g;
	col = mix(col, col*0.45+moon.rgb*(0.10+0.42*smoothstep(0.45,0.85,gl)), pud*0.75);
	float e = COLOR.a; float ns = texture(noise_tex, wpos*0.006).g*0.6+texture(noise_tex, wpos*0.021).r*0.4;
	float a = smoothstep(0.0,0.05, e*1.6 - ns);
	COLOR = vec4(col, c.a*(e >= 0.99 ? 1.0 : a));
}
void light(){
	float nl = max(0.0,dot(NORMAL, LIGHT_DIRECTION)); nl = mix(nl, band(nl,3.0), 0.6);
	float li = max(LIGHT_COLOR.r,max(LIGHT_COLOR.g,LIGHT_COLOR.b)); float lb = mix(li, band(li,6.0), 0.45);
	LIGHT = vec4(LIGHT_COLOR.rgb*(lb/max(li,0.001))*LIGHT_ENERGY*(alb*(0.13+0.40*nl)+vec3(1.0,0.75,0.55)*pow(nl,9.0)*0.02*wet), LIGHT_COLOR.a);
}
