shader_type canvas_item;
render_mode unshaded;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform float asp = 1.777;
void fragment(){
	vec2 m = texture(mask, UV).rg; vec2 q = UV*vec2(asp,1.0);
	float n = texture(noise_tex, q*0.9).r*0.6+texture(noise_tex, q*3.1).g*0.4;
	float b = smoothstep(0.50,0.60, m.r*0.95+n*0.42); float b2 = smoothstep(0.50,0.60, m.r*0.95+texture(noise_tex,(q+vec2(0.004,0.006))*0.9).r*0.252+texture(noise_tex,(q+vec2(0.004,0.006))*3.1).g*0.168);
	float edge = clamp(b-b2,0.0,1.0); vec3 bc = mix(vec3(0.20,0.004,0.006), vec3(0.42,0.015,0.015), n) + vec3(0.9,0.55,0.5)*edge*0.45;
	float f1 = texture(noise_tex, q*2.3).b; float f2 = texture(noise_tex, q*6.1+0.3).b; float vein = smoothstep(0.05,0.0,abs(f1-0.5))+0.7*smoothstep(0.06,0.0,abs(f2-0.5));
	float f = smoothstep(0.32,0.95, m.g+n*0.30-0.05); vec3 fc = vec3(0.62,0.66,0.80)+vein*0.25;
	float a = f*(0.42+0.45*vein); vec3 c = fc; c = mix(c, bc, b); a = max(a, b*0.90);
	COLOR = vec4(c, a);
}
