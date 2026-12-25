shader_type canvas_item;
render_mode unshaded;
// a slow, heavy sheet of blood coming down a wall
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
global uniform vec3 lan;
varying vec2 wpos;
void vertex(){ wpos=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; }
void fragment(){
	float s = texture(noise_tex,vec2(UV.x*0.55,UV.y*0.9-TIME*0.10)).r*0.6+texture(noise_tex,vec2(UV.x*1.7,UV.y*2.2-TIME*0.19)).g*0.4;
	float e = texture(noise_tex,vec2(0.3,UV.y*1.3-TIME*0.05)).r*0.16+0.05; float w = smoothstep(e,e+0.10,UV.x)*smoothstep(e,e+0.10,1.0-UV.x);
	float hi = smoothstep(0.60,0.82,s); vec3 c = mix(vec3(0.10,0.004,0.010),vec3(0.42,0.020,0.030),s)+vec3(0.90,0.36,0.34)*hi*0.30;
	float d = distance(wpos,lan.xy); c += vec3(0.7,0.16,0.08)*lan.z*exp(-d*d/60000.0)*s*0.7;
	COLOR = vec4(c,w*0.96*smoothstep(0.0,0.04,UV.y));
}
