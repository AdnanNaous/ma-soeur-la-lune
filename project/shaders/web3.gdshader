shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// a cobweb: threads from one corner, rings between them, half of them broken, all of it breathing
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 col : source_color = vec4(0.60,0.66,0.80,1.0);
uniform float seed = 0.0;
void vertex(){ float a = UV.x*UV.y*4.0*(1.0-UV.x*0.5); VERTEX.z += sin(TIME*0.9+seed*9.0+UV.x*3.0)*0.05*a+sin(TIME*2.3+seed*5.0)*0.014*a; }
void fragment(){
	vec2 p = UV; float r = length(p); float a = atan(p.y,p.x)/1.5708; float n = 9.0; vec2 q = texture(noise_tex,p*0.7+seed).rg; float id = floor(a*n); float fa = fract(a*n);
	float w = fwidth(a*n)*0.9; float ray = smoothstep(w*1.4,0.0,min(fa,1.0-fa)); float sag = 0.10*sin(fa*3.1416); float ring = (r+sag*r)*13.0; float wr = fwidth(ring)*0.9; float fr = fract(ring); float rg = smoothstep(wr*1.4,0.0,min(fr,1.0-fr));
	float keep = step(0.34,texture(noise_tex,vec2(floor(ring+0.5)*0.137+seed,id*0.093)).b); float m = max(ray*0.9,rg*keep*0.65)*smoothstep(0.98,0.45,r+(q.r-0.5)*0.5)*smoothstep(0.0,0.05,r)*smoothstep(1.0,0.70,p.x)*smoothstep(1.0,0.70,p.y); float dust = smoothstep(0.45,0.8,q.g)*0.03*smoothstep(0.85,0.2,r);
	ALBEDO = col.rgb; ALPHA = clamp(m*0.20+dust,0.0,1.0)*col.a;
}
