shader_type canvas_item;
render_mode unshaded;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float t = 0.0;
uniform float asp = 1.777;
uniform vec2 c = vec2(0.5);
uniform vec4 ink : source_color = vec4(0.008,0.010,0.022,1.0);
void fragment(){
	vec2 q = (UV-c)*vec2(asp,1.0); float n = texture(noise_tex, UV*vec2(asp,1.0)*0.6).r*0.5+texture(noise_tex, UV*vec2(asp,1.0)*1.9+TIME*0.01).g*0.22;
	float d = length(q)/(0.5*length(vec2(asp,1.0))); float v = (1.0-d)*0.55+n*0.75;
	float a = smoothstep(v-0.10, v+0.02, t*1.45);
	COLOR = vec4(ink.rgb + vec3(0.20,0.30,0.6)*smoothstep(0.12,0.0,abs(v-t*1.45+0.03))*step(0.01,t)*(1.0-t), a);
}
