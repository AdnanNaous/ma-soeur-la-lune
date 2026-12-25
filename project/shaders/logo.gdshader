shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// the drawn name: it bleeds into the paper in its own order, the scarf moves, moonlight crosses it now and then
uniform sampler2D red_tex : source_color, filter_linear_mipmap;
uniform sampler2D ord_tex : filter_linear;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float u = 1.0;
uniform float warm = 0.0;
varying vec4 vc;
void vertex(){ vc = COLOR; }
void fragment(){
	vec2 uv = UV;
	float n = texture(noise_tex, uv*vec2(2.6,1.3)).r;
	float o = texture(ord_tex, uv).r+(n-0.5)*0.22;
	float k = smoothstep(0.0,0.16,u*1.35-o);
	float wet = k*(1.0-smoothstep(0.16,0.42,u*1.35-o));                        // the front of the ink is still wet
	vec2 d = vec2(sin(TIME*0.7+uv.y*9.0),cos(TIME*0.6+uv.x*7.0))*0.0010+(vec2(n,texture(noise_tex,uv*2.0+0.4).g)-0.5)*0.05*(1.0-k);
	vec4 l = texture(TEXTURE, uv+d);
	float sw = 0.010*sin(TIME*1.5-uv.x*9.0)+0.005*sin(TIME*3.1-uv.x*21.0); sw *= smoothstep(0.0,0.25,uv.x)*(0.5+uv.x);
	float ru = smoothstep(uv.x-0.05,uv.x+0.02,u*1.5-0.42);
	vec4 r = texture(red_tex, uv+vec2(0.0,sw)); r.a *= ru;
	float gl = exp(-pow((fract(TIME*0.055)*2.4-0.7-uv.x-uv.y*0.35)/0.10,2.0));
	vec3 lc = l.rgb*mix(vec3(0.93,0.96,1.02),vec3(1.04,0.94,0.88),warm)+vec3(0.20,0.26,0.36)*gl+vec3(0.35,0.45,0.62)*wet;
	float la = l.a*k;
	// a breath of light around the letters
	float b = 0.0; for (int i=0;i<8;i++){ float a = float(i)*0.7854; b += textureLod(TEXTURE, uv+vec2(cos(a),sin(a)*2.0)*0.014, 4.0).a; } b *= 0.125*k;
	vec3 col = lc*la; float al = la;
	col = col*(1.0-r.a)+r.rgb*1.15*r.a; al = al*(1.0-r.a)+r.a;
	col += vec3(0.16,0.23,0.38)*b*(1.0-al)*(0.62+0.10*sin(TIME*1.3));
	COLOR = vec4(col,al)*vc.a*1.0;
}
