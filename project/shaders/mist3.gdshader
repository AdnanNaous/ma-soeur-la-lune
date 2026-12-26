shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// mist that lies on the floor of the hall and pours down the stairs
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
global uniform vec3 lan;
uniform vec4 col : source_color = vec4(0.10,0.13,0.22,1.0);
uniform float power = 0.5;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 p = vec2(wp.x+wp.z*3.1,wp.y*2.2+wp.z*1.7); float t = TIME*0.02; vec2 w = (texture(noise_tex,p*0.05+t).rg-0.5)*0.2; float n = texture(noise_tex,p*vec2(0.055,0.11)+w+vec2(t*1.3,t*0.4)).r*0.6+texture(noise_tex,p*vec2(0.17,0.31)+w+vec2(t*2.6,-t*0.8)).g*0.4;
	float b = smoothstep(0.0,0.22,UV.y)*smoothstep(1.0,0.70,UV.y)*smoothstep(0.0,0.08,UV.x)*smoothstep(1.0,0.92,UV.x); float d = distance(wp.xy*vec2(100.0,-100.0),lan.xy); vec3 c = col.rgb*(0.6+0.9*n)+vec3(1.0,0.5,0.2)*lan.z*exp(-d*d/60000.0)*0.20;
	ALBEDO = c; ALPHA = smoothstep(0.36,0.80,n)*b*power;
}
