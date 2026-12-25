shader_type canvas_item;
global uniform float wind;
global uniform vec4 amb : source_color;
global uniform vec4 moon : source_color;
global uniform vec2 moon_dir;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float sway = 0.0;
uniform float gain = 1.0;
uniform vec4 flash : source_color = vec4(1.0,1.0,1.0,0.0);
uniform float dissolve = 0.0;
uniform vec4 edge : source_color = vec4(0.6,0.8,1.0,1.0);
uniform float cloth = 0.0;
uniform float use_nrm = 1.0;
uniform float wet = 0.0;
uniform float ink = 0.0;
uniform float rimk = 0.0;
uniform vec4 rimc : source_color = vec4(0.62,0.74,1.0,1.0);
uniform float cel = 0.75;
global uniform float gobo;
global uniform sampler2D gobo_tex : repeat_enable, filter_linear_mipmap;
float branch(vec2 p, float w, float t){ vec2 q = p*vec2(0.00062,0.00070)+vec2(p.y*0.00018,0.0); q.x += w*0.016+0.0045*sin(t*0.9+p.y*0.004)+0.0022*sin(t*2.3+p.x*0.006); float a = texture(gobo_tex,q).r; float b = texture(gobo_tex,q*0.55+vec2(0.31+w*0.010,0.2)).r; return smoothstep(0.10,0.95,a*0.70+b*0.45)*gobo*0.85; }
varying float fx;
varying vec3 alb;
varying vec2 wpos;
float band(float x, float n){ float f = x*n; float i = floor(f); return (i + smoothstep(0.38,0.62,fract(f)))/n; }
void vertex(){ fx = sign(MODEL_MATRIX[0][0]+0.00001); wpos=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; }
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
	alb = c.rgb*gain*vc.rgb;
	float nl = max(0.0, dot(n, normalize(vec3(moon_dir, 0.35)))); nl = mix(nl, band(nl,3.0), cel);
	float up = n.y*0.5+0.5; up = mix(up, band(up,3.0), cel*0.7);
	float br = branch(wpos,wind,TIME); vec3 col = alb*(amb.rgb*(0.45+0.75*up)*(1.0-0.30*br) + moon.rgb*nl*0.95*(1.0-0.80*br));
	if (ink > 0.0) { float rl = smoothstep(0.52,0.60, dot(n.xy, normalize(moon_dir)))*smoothstep(0.75,0.45,n.z); col += moon.rgb*rl*(0.35+0.5*alb)*(1.0-line); float hl = smoothstep(0.90,0.94,dot(n,normalize(vec3(moon_dir,0.9)))); col += (moon.rgb*0.5+amb.rgb*0.6)*hl*0.22*(1.0-line); }
	if (rimk > 0.0) { vec2 o1 = TEXTURE_PIXEL_SIZE*vec2(3.2*fx,-3.6); float ea = c.a-texture(TEXTURE,uv+o1).a; float eb = c.a-texture(TEXTURE,uv+vec2(-o1.x*0.8,o1.y*0.5)).a; col += rimc.rgb*(clamp(ea,0.0,1.0)*0.9+clamp(eb,0.0,1.0)*0.40)*rimk; col += alb*rimc.rgb*0.16*rimk; }
	col += moon.rgb*pow(nl,14.0)*0.10*wet;
	col = mix(col, flash.rgb, flash.a);
	float a = oa*vc.a;
	if (dissolve > 0.0) {
		float ns = texture(noise_tex, wpos*0.0045+vec2(0.0,-TIME*0.08)).r*0.75 + texture(noise_tex, wpos*0.016).g*0.25;
		float d = ns - dissolve*1.15 + 0.08;
		a *= smoothstep(0.0, 0.02, d);
		col += edge.rgb*smoothstep(0.10,0.0,d)*2.2;
	}
	COLOR = vec4(col, a);
}
void light(){
	float nl = max(0.0,dot(NORMAL, LIGHT_DIRECTION)); nl = mix(nl, band(nl,3.0), cel);
	float li = max(LIGHT_COLOR.r,max(LIGHT_COLOR.g,LIGHT_COLOR.b)); float lb = mix(li, band(li,6.0), cel*0.55); vec3 lc = LIGHT_COLOR.rgb*(lb/max(li,0.001));
	float sp = pow(max(0.0, normalize(LIGHT_DIRECTION+vec3(0.0,0.0,1.0)).z*0.4+nl*0.6), 18.0)*0.25*wet;
	LIGHT = vec4(lc*LIGHT_ENERGY*(alb*(0.22+0.80*nl)+sp*0.3), LIGHT_COLOR.a);
}
