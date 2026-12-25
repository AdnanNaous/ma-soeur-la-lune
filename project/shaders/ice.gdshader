shader_type canvas_item;
render_mode unshaded;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
// the already blurred 1/12 size copy of the last frame: a soft mirror for the price of one small fetch (no full-screen copy)
uniform sampler2D scr : filter_linear, repeat_disable, hint_default_black;
uniform vec4 deep : source_color = vec4(0.016,0.028,0.055,1.0);
uniform float crack = 0.0;
uniform float len = 1000.0;
varying vec2 wpos;
void vertex(){ wpos=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; }
void fragment(){
	float d = UV.y;
	// broken rim: both ends crumble instead of stopping at a ruler edge
	float ex = min(UV.x,1.0-UV.x)*len; float rg = texture(noise_tex, vec2(d*0.55,wpos.x*0.0002)).r*90.0+texture(noise_tex, vec2(d*2.1,0.3)).g*34.0;
	float cut = ex-rg*(0.35+d)-d*46.0;
	float n = texture(noise_tex, vec2(wpos.x*0.0012, d*0.9)).r-0.5; float n2 = texture(noise_tex, vec2(wpos.x*0.006+TIME*0.004, d*3.5)).g-0.5;
	vec2 suv = SCREEN_UV; float h = d/fwidth(d)*SCREEN_PIXEL_SIZE.y;
	vec2 r = vec2(suv.x + n2*0.012*(0.3+d), max(0.002, suv.y - 2.0*h*1.15 - n*0.03*d));
	vec3 ref = texture(scr, r).rgb;
	vec3 c = mix(deep.rgb, ref*vec3(0.92,0.92,1.02), mix(0.80,0.30,d));
	float ck = texture(noise_tex, vec2(wpos.x*0.0021,d*1.3)+n*0.06).b; float line = smoothstep(0.018,0.0,abs(ck-0.5));
	float ck2 = texture(noise_tex, vec2(wpos.x*0.0052,d*2.6)+0.4).b; line += 0.6*smoothstep(0.014,0.0,abs(ck2-0.5));
	c += vec3(0.55,0.42,0.50)*line*(0.16+0.55*crack);
	c += vec3(0.45,0.30,0.38)*smoothstep(0.52,0.9,n+0.5)*0.12;
	c += vec3(0.85,0.45,0.42)*smoothstep(0.035,0.0,d)*0.35;
	c += vec3(0.60,0.52,0.66)*smoothstep(16.0,0.0,cut)*0.55*(1.0-d*0.6);
	COLOR = vec4(c, smoothstep(0.0,3.0,cut));
}
