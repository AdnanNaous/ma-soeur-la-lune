shader_type canvas_item;
render_mode unshaded;
// the dialogue ground: night rising from the bottom of the screen, thinning like smoke at the top
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
void fragment(){
	float n = texture(noise_tex,vec2(UV.x*0.9+TIME*0.006,UV.y*0.35-TIME*0.010)).r*0.6+texture(noise_tex,vec2(UV.x*2.3-TIME*0.009,UV.y*0.8)).g*0.4;
	float a = smoothstep(0.02,0.52,UV.y+(n-0.5)*0.34);
	COLOR = vec4(mix(vec3(0.030,0.042,0.082),vec3(0.006,0.008,0.018),smoothstep(0.1,0.8,UV.y)),a*0.93*COLOR.a);
}
