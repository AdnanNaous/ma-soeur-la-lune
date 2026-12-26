shader_type canvas_item;
render_mode unshaded, blend_add;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
// light falling through fog: many thin beams with one source, smoke drifting across them, dust that shines for a moment
#include "res://shaders/air.gdshaderinc"
uniform vec4 col : source_color = vec4(0.95,0.26,0.20,1.0);
uniform float power = 0.35;
uniform float seed = 0.0;
uniform float asp = 2.4;
float hs(vec2 p){ return fract(sin(dot(p,vec2(41.3,289.1)))*45758.5453); }
void fragment(){
	float x = 0.5+(UV.x-0.5)/(0.55+0.45*UV.y); float t = TIME;
#if LQ <= 1
	float s = texture(noise_tex, vec2(x*0.30+seed+t*0.0040, 0.3+seed)).r; s = 0.22+0.98*smoothstep(0.32,0.72,s); float d = 0.55;
#else
	float s = texture(noise_tex, vec2(x*0.13+seed+t*0.0035, 0.3+seed)).r*0.6+texture(noise_tex, vec2(x*0.41+seed-t*0.0060, 0.8+seed)).g*0.4; s = 0.22+0.98*smoothstep(0.32,0.72,s);
	float d = texture(noise_tex, vec2(x*0.50+t*0.012, UV.y*0.62*max(1.0,asp*0.4)-t*0.010)+seed).g;
#if LQ >= 3
	d = d*0.62+texture(noise_tex, vec2(x*1.3+t*0.024, UV.y*1.6-t*0.016)+seed).r*0.38;
#endif
#endif
	float hx = clamp(1.0-abs(x-0.5)*2.0,0.0,1.0); float e = hx*hx*(3.0-2.0*hx)*smoothstep(0.0,0.26,UV.y)*pow(1.0-UV.y,1.15);
	float mo = 0.0;
#if LQ >= 3
	for (int i=0;i<2;i++){ float f = 13.0+9.0*float(i); vec2 g = vec2(UV.x*f+sin(t*0.23+UV.y*5.0)*0.5,UV.y*f*asp-t*(0.20+0.12*float(i))); vec2 id = floor(g); float r = hs(id+seed); vec2 q = fract(g)-0.5-(vec2(hs(id+3.1),hs(id+7.7))-0.5)*0.6; mo += step(0.72,r)*smoothstep(0.10,0.0,length(q))*(0.5+0.5*sin(t*(0.6+r*2.0)+r*40.0)); }
#endif
	COLOR = vec4(col.rgb*power*e*(s*(0.10+1.35*smoothstep(0.22,0.80,d))+mo*1.3), 1.0);
}
