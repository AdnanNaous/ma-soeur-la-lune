shader_type canvas_item;
render_mode unshaded;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D next_tex : source_color, filter_linear_mipmap;
uniform float mixv = 0.0;
uniform sampler2D hair : filter_linear_mipmap, hint_default_black;
uniform float has_hair = 0.0;
uniform float gust = 0.0;
uniform float talk = 0.0;
uniform float seed = 0.0;
void fragment(){
	vec2 uv = UV; float below = smoothstep(0.12,0.62,uv.y);
	// each lock swings with its own phase, tips further than roots
	float ph = floor(uv.x*30.0)*0.7+seed; float sw = (sin(TIME*1.5+uv.y*5.0+ph*0.35)*0.0052 + sin(TIME*3.4+uv.y*11.0+ph)*0.0020 + gust*0.032*(0.75+0.25*sin(TIME*5.0+ph)))*below*has_hair;
	vec2 q = uv+vec2(sw, abs(sw)*0.25); float m = max(texture(hair,q).r, texture(hair,uv).r)*has_hair;
	vec2 fu = mix(uv,q,smoothstep(0.02,0.35,m));
	// the dark at the rim is smoke, and it never holds still
	float n1 = texture(noise_tex,uv*vec2(1.3,1.0)+vec2(seed*0.17,TIME*0.030)).r; float n2 = texture(noise_tex,uv*vec2(2.6,2.0)-vec2(TIME*0.018,-TIME*0.052)).g;
	vec4 a0 = texture(TEXTURE,fu); float rim = smoothstep(0.98,0.55,a0.a);
	fu += (vec2(n1,n2)-0.5)*0.055*rim;
	vec4 a = texture(TEXTURE,fu); vec4 b = texture(next_tex,fu); vec4 c = mix(a,b,mixv);
	c.a *= mix(1.0,smoothstep(0.18,0.62,n1*0.55+n2*0.45+c.a*0.55),rim);
	// no mouth to move: the two lights speak instead
	float l = min(c.r,min(c.g,c.b)); float e = smoothstep(0.62,0.90,l)*smoothstep(0.72,0.55,uv.y)*smoothstep(0.10,0.20,uv.y);
	c.rgb += c.rgb*e*(0.10*sin(TIME*1.3+seed)+talk*0.22*(0.5+0.5*sin(TIME*15.0+seed)*sin(TIME*6.3)));
	COLOR = c*COLOR;
}
