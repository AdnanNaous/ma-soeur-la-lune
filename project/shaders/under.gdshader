shader_type canvas_item;
render_mode unshaded;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float glow = 0.2; uniform float melt = 0.0; uniform float crack = 0.0; uniform float asp = 1.777; uniform float dark = 1.0;
void fragment(){
	vec2 q = (UV-vec2(0.5,0.47))*vec2(asp,1.0); float d = length(q);
	float n = texture(noise_tex,q*0.55+vec2(TIME*0.006,0.0)).r; float n2 = texture(noise_tex,q*1.7-vec2(0.0,TIME*0.01)).g;
	float ck = smoothstep(0.012,0.0,abs(texture(noise_tex,q*0.42+n2*0.05).b-0.5))+0.6*smoothstep(0.012,0.0,abs(texture(noise_tex,q*1.1+0.3).b-0.5));
	float a = atan(q.y,q.x); float br = smoothstep(0.05,0.0,abs(fract(a*1.75+n*0.8)-0.5)-0.012)*smoothstep(crack*1.3,0.0,d)*step(0.01,crack);
	vec3 c = mix(vec3(0.035,0.020,0.045),vec3(0.006,0.012,0.026),smoothstep(0.0,0.9,d+n*0.2));
	c += vec3(1.0,0.45,0.18)*exp(-d*d*(9.0-5.0*melt))*glow*(0.55+0.3*n); c += vec3(0.75,0.12,0.10)*exp(-pow(length(q-vec2(0.55,-0.42)),2.0)*7.0)*0.55;
	c += vec3(0.55,0.42,0.50)*ck*(0.10+0.35*glow*exp(-d*1.6)); c += vec3(1.0,0.85,0.75)*br*1.2;
	float fr = smoothstep(0.30,0.75,n*0.6+n2*0.4+d*0.35-melt*0.35*smoothstep(0.9,0.0,d)); c = mix(c,vec3(0.24,0.23,0.31)*(0.4+0.8*glow),fr*0.42);
	c += vec3(1.0,0.7,0.5)*smoothstep(0.985,1.0,texture(noise_tex,q*2.7+vec2(0.0,TIME*0.03)).r)*0.6;
	c *= 1.0-0.75*smoothstep(0.45,1.15,d); COLOR = vec4(c*(1.0-dark),1.0);
}
