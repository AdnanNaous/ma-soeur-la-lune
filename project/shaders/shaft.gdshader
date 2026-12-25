shader_type canvas_item;
render_mode unshaded, blend_add;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 col : source_color = vec4(0.95,0.26,0.20,1.0);
uniform float power = 0.35;
uniform float seed = 0.0;
void fragment(){
	float x = UV.x; float s = texture(noise_tex, vec2(x*0.22+seed+TIME*0.004, 0.3+seed)).r; s = smoothstep(0.38,0.75,s);
	float d = texture(noise_tex, vec2(x*0.7-TIME*0.01, UV.y*0.9-TIME*0.018)+seed).g;
	float e = smoothstep(0.0,0.25,x)*smoothstep(1.0,0.75,x)*smoothstep(0.0,0.10,UV.y)*pow(1.0-UV.y,0.9);
	COLOR = vec4(col.rgb*power*s*e*(0.55+0.9*d), 1.0);
}
