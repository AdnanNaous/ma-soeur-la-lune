shader_type canvas_item;
render_mode unshaded;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
#include "res://shaders/air.gdshaderinc"
#if LQ <= 1
#define DECKS 1
#define SHADE 0.5
#elif LQ <= 3
#define DECKS 2
#define SHADE texture(noise_tex,p+l*vec2(0.9,1.8)).r
#else
#define DECKS 3
#define SHADE deck(p+l*vec2(0.9,1.8))
#endif
uniform vec4 top : source_color = vec4(0.006,0.010,0.024,1.0);
uniform vec4 mid : source_color = vec4(0.018,0.030,0.062,1.0);
uniform vec4 low : source_color = vec4(0.052,0.074,0.118,1.0);
uniform vec2 moon_uv = vec2(0.6,0.3);
uniform float asp = 1.777;
uniform float scroll = 0.0;
uniform float stars = 1.0;
uniform float glow = 1.0;
uniform float red = 0.2;
uniform float disc = 0.24;   // radius of the moon, in heights of the picture
float hash(vec2 p){ p = fract(p*vec2(123.34,456.21)); p += dot(p,p+45.32); return fract(p.x*p.y); }
// one layer of stars: random place, size, colour and twinkle in every cell
vec3 field(vec2 q, float cells, float dens, float size){
	vec2 g = q*cells; vec2 id = floor(g); vec2 f = fract(g); float h = hash(id); vec2 o = vec2(hash(id+3.1),hash(id+7.7))*0.7+0.15;
	float on = step(1.0-dens,h); float mag = pow(hash(id+11.3),5.0); float r = size*(0.45+1.4*mag); float d = distance(f,o);
	float tw = 0.72+0.28*sin(TIME*(0.7+hash(id+5.5)*3.2)+h*40.0); vec3 tint = mix(vec3(1.0,0.82,0.66),vec3(0.70,0.82,1.0),hash(id+19.0));
	float core = smoothstep(r,0.0,d); float halo = mag*smoothstep(r*5.0,0.0,d)*0.16;
	return tint*(core*(0.35+1.3*mag)+halo)*tw*on;
}
#if LQ <= 1
float deck(vec2 p){ return texture(noise_tex,p).r*0.62+texture(noise_tex,p*2.6+0.31).g*0.38; }
#else
float deck(vec2 p){ return texture(noise_tex,p).r*0.56+texture(noise_tex,p*2.6+0.31).g*0.29+texture(noise_tex,p*6.1+vec2(TIME*0.0012,0.7)).b*0.15; }
#endif
void fragment(){
	vec2 uv = UV; vec3 c = mix(top.rgb, mid.rgb, smoothstep(0.0,0.55,uv.y)); c = mix(c, low.rgb, smoothstep(0.42,1.0,uv.y));
	vec2 q = vec2(uv.x*asp, uv.y); vec2 mq = vec2(moon_uv.x*asp, moon_uv.y); vec2 to = mq-q; float md = length(to); vec2 s = q+vec2(scroll*0.6,0.0);
	float clear = smoothstep(disc*1.0,disc*2.4,md)*smoothstep(0.92,0.30,uv.y)*stars; float band = 0.0;
	if (clear > 0.001) {
#if LQ >= 2
		// the Milky Way: a leaning band of dust, brighter where it is thick, split by a dark lane
		vec2 b = mat2(vec2(0.80,0.60),vec2(-0.60,0.80))*(s-vec2(0.55,0.16)); float n1 = texture(noise_tex,b*vec2(0.9,2.1)).r; float n2 = texture(noise_tex,b*vec2(2.7,5.0)+0.37).g;
		band = exp(-pow(b.y*4.6+(n1-0.5)*0.9,2.0)); float lane = smoothstep(0.42,0.62,n2*0.6+n1*0.4)*exp(-pow(b.y*11.0+(n2-0.5)*1.2,2.0));
		c += mix(vec3(0.10,0.13,0.24),vec3(0.24,0.22,0.27),n1)*band*(0.35+0.9*n2)*(1.0-0.75*lane)*0.50*clear;
#endif
#if LQ <= 1
		c += field(s,48.0,0.16,0.066)*clear;
#elif LQ == 2
		c += (field(s,34.0,0.10,0.060) + field(s+4.7,70.0,0.16+0.30*band,0.075)*0.62)*clear;
#else
		c += (field(s,34.0,0.10,0.060) + field(s+4.7,70.0,0.16+0.30*band,0.075)*0.62 + field(s+9.1,140.0,0.18+0.50*band,0.10)*0.34)*clear;
#endif
	}
	// light spilt into the air round the disc. Red stays close to the moon, further out the night takes the colour back
	float e = max(0.0,md-disc*0.92); vec3 near = mix(vec3(0.62,0.74,1.0),vec3(1.0,0.27,0.13),red); vec3 far = mix(vec3(0.20,0.28,0.46),vec3(0.30,0.085,0.13),red);
	vec3 halo = near*exp(-e*17.0)*0.26+far*exp(-e*5.0)*0.30+near*smoothstep(0.030,0.0,abs(md-disc*1.62))*0.018; c += halo*glow;
	// three decks of cloud, each at its own height and speed. They carry their own shade and burn where they cross the moon
	vec2 l = to/max(md,1e-3)*0.030; float t = TIME;
	for (int i = 0; i < DECKS; i++) {
		float f = float(i);
		vec2 p = vec2(q.x*(0.20+0.17*f)+t*(0.0026+0.0031*f)+scroll*(0.05+0.05*f)+f*0.37, q.y*(0.80+0.72*f)+f*0.23);
		float d = deck(p); float cov = smoothstep(0.47+0.03*f,0.76,d)*smoothstep(0.0,0.22,uv.y+0.04*f); float sh = clamp(0.55+(d-SHADE)*3.2,0.0,1.0);
		vec3 body = mix(mid.rgb*0.55,low.rgb*1.25,uv.y)*(0.55+0.75*sh); vec3 lit = (near*exp(-e*6.5)*0.62+far*exp(-e*3.0)*0.40)*glow*(0.25+1.05*sh);
		lit += near*smoothstep(0.62,0.50,d)*smoothstep(0.40,0.52,d)*exp(-e*9.0)*0.34*glow;   // the thin edge of a cloud holds the most light
		c = mix(c,body+lit,cov*(0.62-0.12*f));
	}
	COLOR = vec4(c,1.0);
}
