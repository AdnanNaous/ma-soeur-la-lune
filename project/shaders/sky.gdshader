shader_type canvas_item;
render_mode unshaded;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 top : source_color = vec4(0.006,0.010,0.024,1.0);
uniform vec4 mid : source_color = vec4(0.018,0.030,0.062,1.0);
uniform vec4 low : source_color = vec4(0.052,0.074,0.118,1.0);
uniform vec2 moon_uv = vec2(0.6,0.3);
uniform float asp = 1.777;
uniform float scroll = 0.0;
uniform float stars = 1.0;
uniform float glow = 1.0;
uniform float red = 0.2;
float hash(vec2 p){ p = fract(p*vec2(123.34,456.21)); p += dot(p,p+45.32); return fract(p.x*p.y); }
// one layer of stars: random place, size, colour and twinkle in every cell
vec3 field(vec2 q, float cells, float dens, float size){
	vec2 g = q*cells; vec2 id = floor(g); vec2 f = fract(g); float h = hash(id); vec2 o = vec2(hash(id+3.1),hash(id+7.7))*0.7+0.15;
	float on = step(1.0-dens,h); float mag = pow(hash(id+11.3),5.0); float r = size*(0.45+1.4*mag); float d = distance(f,o);
	float tw = 0.72+0.28*sin(TIME*(0.7+hash(id+5.5)*3.2)+h*40.0); vec3 tint = mix(vec3(1.0,0.82,0.66),vec3(0.70,0.82,1.0),hash(id+19.0));
	float core = smoothstep(r,0.0,d); float halo = mag*smoothstep(r*5.0,0.0,d)*0.16; float spike = mag*smoothstep(r*7.0,0.0,abs(f.x-o.x)+abs(f.y-o.y)*9.0)*0.25+mag*smoothstep(r*7.0,0.0,abs(f.y-o.y)+abs(f.x-o.x)*9.0)*0.25;
	return tint*(core*(0.35+1.3*mag)+halo+spike)*tw*on;
}
void fragment(){
	vec2 uv = UV; vec3 c = mix(top.rgb, mid.rgb, smoothstep(0.0,0.55,uv.y)); c = mix(c, low.rgb, smoothstep(0.42,1.0,uv.y));
	vec2 q = vec2(uv.x*asp, uv.y); float md = distance(q, vec2(moon_uv.x*asp, moon_uv.y)); vec2 s = q+vec2(scroll*0.6,0.0);
	float clear = smoothstep(0.10,0.42,md)*smoothstep(0.92,0.30,uv.y);
	// the Milky Way: a leaning band of dust, brighter where it is thick, split by a dark lane
	vec2 b = mat2(vec2(0.80,0.60),vec2(-0.60,0.80))*(s-vec2(0.55,0.16)); float n1 = texture(noise_tex,b*vec2(0.9,2.1)).r; float n2 = texture(noise_tex,b*vec2(2.7,5.0)+0.37).g;
	float band = exp(-pow(b.y*4.6+(n1-0.5)*0.9,2.0)); float lane = smoothstep(0.42,0.62,n2*0.6+n1*0.4)*exp(-pow(b.y*11.0+(n2-0.5)*1.2,2.0));
	vec3 mw = mix(vec3(0.10,0.13,0.24),vec3(0.26,0.23,0.27),n1)*band*(0.35+0.9*n2)*(1.0-0.75*lane);
	c += mw*0.55*stars*clear;
#if LQ >= 2
	c += (field(s,34.0,0.10,0.060)*1.0 + field(s+4.7,70.0,0.16+0.30*band,0.075)*0.62 + field(s+9.1,140.0,0.18+0.50*band,0.10)*0.34)*stars*clear;
#else
	c += (field(s,34.0,0.10,0.060)+field(s+4.7,70.0,0.16+0.30*band,0.085)*0.80)*stars*clear;
#endif
	// a red halo that stays close to the moon
	c += (mix(vec3(0.20,0.28,0.46),vec3(0.55,0.10,0.075),red)*exp(-md*5.0)*0.46 + mix(vec3(0.62,0.74,1.0),vec3(1.0,0.34,0.22),red)*exp(-md*13.0)*0.40)*glow;
	// two decks of thin cloud; they glow only where they cross the moon
	float h1 = texture(noise_tex, vec2(q.x*0.26+TIME*0.0042+scroll*0.05, q.y*0.95)).r*0.60+texture(noise_tex, vec2(q.x*0.70+TIME*0.0075+scroll*0.05, q.y*2.3+0.3)).g*0.40;
	float h2 = texture(noise_tex, vec2(q.x*0.52-TIME*0.0030+0.4, q.y*1.9+0.1)).b*0.62+texture(noise_tex, vec2(q.x*1.6-TIME*0.0060, q.y*4.4)).r*0.38;
	float k1 = smoothstep(0.50,0.80,h1)*smoothstep(0.02,0.25,uv.y); float k2 = smoothstep(0.54,0.78,h2)*0.6;
	vec3 lit = mix(vec3(0.46,0.58,0.84),vec3(0.92,0.30,0.22),red)*exp(-md*5.4)*glow; vec3 base = mix(mid.rgb*1.25, low.rgb*1.15, uv.y);
	c = mix(c, base+lit*0.85, k1*0.66); c = mix(c, base*1.12+lit*0.55, k2*0.42);
	COLOR = vec4(c,1.0);
}
