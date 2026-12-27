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
	// mist goes before the dark: wide, grey-blue, thin at its edge. Nothing in it shines
	float a = smoothstep(v-0.34, v+0.06, t*1.9-0.34); float e = smoothstep(0.02,0.45,a)*smoothstep(1.0,0.60,a)*smoothstep(0.0,0.10,t);
	COLOR = vec4(ink.rgb + vec3(0.055,0.068,0.092)*e*(1.0-t*0.6), a);
}
