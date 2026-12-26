shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// light standing in dusty air. COLOR.a is strength along the beam, UV.x goes across it
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 col : source_color = vec4(0.9,0.25,0.2,1.0);
uniform float power = 1.0;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	float x = 1.0-abs(UV.x*2.0-1.0); float e = x*x*(3.0-2.0*x); float s = texture(noise_tex,vec2(UV.x*0.42+wp.z*0.11,0.3+TIME*0.004)).r; s = 0.25+1.0*smoothstep(0.34,0.68,s);
	float d = texture(noise_tex,vec2(wp.x*0.13+TIME*0.011,wp.y*0.17-TIME*0.013)).g*0.6+texture(noise_tex,vec2(wp.x*0.41-TIME*0.017,wp.y*0.47+TIME*0.008)).b*0.4;
	ALBEDO = col.rgb*power*e*s*(0.25+1.25*smoothstep(0.28,0.72,d))*COLOR.a; ALPHA = 1.0;
}
