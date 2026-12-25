shader_type canvas_item;
render_mode unshaded, blend_add;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 col : source_color = vec4(0.95,0.26,0.20,1.0);
uniform float power = 0.35;
uniform float seed = 0.0;
uniform float asp = 2.4;
float hs(vec2 p){ return fract(sin(dot(p,vec2(41.3,289.1)))*45758.5453); }
void fragment(){
	float x = 0.5+(UV.x-0.5)/(0.62+0.38*UV.y); float s = texture(noise_tex, vec2(x*0.13+seed+TIME*0.004, 0.3+seed)).r; s = 0.35+0.65*smoothstep(0.30,0.80,s);
	float d = texture(noise_tex, vec2(x*0.7-TIME*0.01, UV.y*0.9-TIME*0.018)+seed).g;
	float hx = clamp(1.0-abs(x-0.5)*2.0,0.0,1.0); float e = hx*hx*(3.0-2.0*hx)*smoothstep(0.0,0.22,UV.y)*pow(1.0-UV.y,1.3);
	float mo = 0.0;
#if LQ >= 2
	for (int i=0;i<2;i++){ float f = 13.0+9.0*float(i); vec2 g = vec2(UV.x*f+sin(TIME*0.23+UV.y*5.0)*0.5,UV.y*f*asp-TIME*(0.20+0.12*float(i))); vec2 id = floor(g); float r = hs(id+seed); vec2 q = fract(g)-0.5-(vec2(hs(id+3.1),hs(id+7.7))-0.5)*0.6; mo += step(0.72,r)*smoothstep(0.10,0.0,length(q))*(0.5+0.5*sin(TIME*(0.6+r*2.0)+r*40.0)); }
#endif
	COLOR = vec4(col.rgb*power*e*(s*(0.35+0.75*d)+mo*1.5), 1.0);
}
