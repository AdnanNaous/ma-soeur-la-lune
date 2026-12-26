shader_type canvas_item;
render_mode unshaded;
// a sheet of fog between two layers of a loading scene
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 col : source_color = vec4(0.07,0.095,0.15,1.0);
uniform float k = 0.5;
uniform float sp = 1.0;
uniform float seed = 0.0;
void fragment(){
	vec2 p = UV*vec2(2.6,0.42)+seed; float t = TIME*0.012*sp;
	p += (texture(noise_tex,p*0.8+vec2(t*0.5,-t*0.3)).gb-0.5)*0.18;
	float n = texture(noise_tex,p*0.55+vec2(-t*1.4,t*0.2)).r*0.58+texture(noise_tex,p*1.7+vec2(-t*2.8,0.0)).g*0.42;
	float v = smoothstep(0.0,0.5,UV.y)*smoothstep(1.0,0.5,UV.y); float d = smoothstep(0.26,0.80,n);
	COLOR = vec4(col.rgb*(1.25+0.9*d),v*v*(0.35+0.95*d)*k*COLOR.a);
}
