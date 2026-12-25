shader_type canvas_item;
render_mode unshaded;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float red = 0.2; // how much blood is in it: bone white over the village, red over the lake
void fragment(){
	vec4 c = texture(TEXTURE, UV);
	float n = texture(noise_tex, vec2(UV.x*0.5+TIME*0.006, UV.y*0.7)).r*0.6+texture(noise_tex, vec2(UV.x+TIME*0.010, UV.y*1.7)).g*0.4;
	float cl = smoothstep(0.52,0.80,n)*0.55;
	float l = dot(c.rgb,vec3(0.62,0.28,0.10)); vec3 bone = pow(vec3(l),vec3(0.86))*vec3(1.16,1.22,1.36);
	float rd = smoothstep(0.10,0.72,red); vec3 m = mix(bone,c.rgb*vec3(1.12,0.86,0.80),rd); // no pink on the way from bone to blood
	COLOR = vec4(mix(m, mix(vec3(0.070,0.095,0.16),vec3(0.16,0.035,0.04),red), cl), c.a*COLOR.a);
}
