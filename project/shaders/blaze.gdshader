shader_type canvas_item;
render_mode unshaded, blend_add;
// a fire in a hearth: tongues that rise, tear off and come again
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float seed = 0.0;
void fragment() {
	float y = 1.0-UV.y;
	float x = (UV.x-0.5)*2.0;
	float t = TIME;
	float n = texture(noise_tex,vec2(UV.x*0.34+seed,UV.y*0.22+t*0.21)).r;
	float m = texture(noise_tex,vec2(UV.x*0.71-seed,UV.y*0.40+t*0.38)).g;
	float w = n*0.62+m*0.38-0.5;
	x += w*0.55*y;
	float f = 1.02-abs(x)*(0.80+0.5*y)-y*(0.86-0.18*sin(t*1.7+seed*6.0))+w*(1.0+y*1.9);
	f = smoothstep(0.02,0.62,f)*smoothstep(0.0,0.08,y)*smoothstep(1.0,0.80,y);
	vec3 c = mix(vec3(0.62,0.07,0.01),vec3(1.0,0.46,0.12),smoothstep(0.10,0.70,f));
	c = mix(c,vec3(1.0,0.86,0.52),smoothstep(0.66,1.0,f)*0.8);
	COLOR = vec4(c*f*1.35,1.0);
}
