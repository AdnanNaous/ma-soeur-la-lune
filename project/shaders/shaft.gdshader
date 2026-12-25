shader_type canvas_item;
render_mode unshaded, blend_add;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 col : source_color = vec4(0.95,0.26,0.20,1.0);
uniform float power = 0.35;
uniform float seed = 0.0;
void fragment(){
	// the beam widens as it falls and its rim dissolves, so it never shows a straight cut edge
	float w = mix(0.62,1.0,UV.y); float x = (UV.x-0.5)/w+0.5;
	float s = texture(noise_tex, vec2(x*0.22+seed+TIME*0.004, 0.3+seed)).r; s = smoothstep(0.34,0.78,s);
	float d = texture(noise_tex, vec2(x*0.7-TIME*0.01, UV.y*0.9-TIME*0.018)+seed).g;
	float e = pow(clamp(sin(clamp(x,0.0,1.0)*3.14159),0.0,1.0),1.8)*smoothstep(0.0,0.22,UV.y)*pow(1.0-UV.y,1.35);
	COLOR = vec4(col.rgb*power*s*e*(0.45+1.0*d), 1.0);
}
