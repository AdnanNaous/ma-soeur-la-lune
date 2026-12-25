shader_type canvas_item;
render_mode unshaded;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
void fragment(){
	vec4 c = texture(TEXTURE, UV);
	float n = texture(noise_tex, vec2(UV.x*0.5+TIME*0.006, UV.y*0.7)).r*0.6+texture(noise_tex, vec2(UV.x+TIME*0.010, UV.y*1.7)).g*0.4;
	float cl = smoothstep(0.52,0.80,n)*0.55;
	vec3 m = c.rgb*1.25;
	COLOR = vec4(mix(m, vec3(0.16,0.035,0.04), cl), c.a*COLOR.a);
}
