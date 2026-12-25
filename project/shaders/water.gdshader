shader_type canvas_item;
render_mode unshaded;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
void fragment(){
	vec2 p = UV*vec2(0.9,2.6); float n = texture(noise_tex, p*1.3+vec2(TIME*0.03,TIME*0.05)).r; float n2 = texture(noise_tex, p*3.1-vec2(TIME*0.05,TIME*0.02)).g;
	float top = 0.012+0.006*sin(UV.x*26.0+TIME*3.0)+0.010*(n-0.5); float a = smoothstep(top-0.002,top+0.002,UV.y);
	float foam = smoothstep(0.018,0.0,abs(UV.y-top))*(0.5+n2);
	vec3 c = mix(vec3(0.035,0.045,0.085),vec3(0.006,0.008,0.018),smoothstep(0.0,0.25,UV.y))+vec3(0.45,0.10,0.10)*smoothstep(0.62,0.80,n*0.6+n2*0.4)*exp(-UV.y*14.0)*0.6;
	c += vec3(0.75,0.62,0.70)*foam*0.55;
	COLOR = vec4(c, a*mix(0.80,0.97,smoothstep(0.0,0.12,UV.y)));
}
