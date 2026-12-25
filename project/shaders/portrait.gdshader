shader_type canvas_item;
render_mode unshaded;
uniform sampler2D next_tex : source_color, filter_linear_mipmap;
uniform float mixv = 0.0;
uniform sampler2D hair : filter_linear_mipmap, hint_default_black;
uniform float has_hair = 0.0;
uniform float gust = 0.0;
uniform float talk = 0.0;
uniform float seed = 0.0;
void fragment(){
	vec2 uv = UV; float below = smoothstep(0.12,0.62,uv.y);
	// strand physics: each lock swings with its own phase, tips further than roots
	float ph = floor(uv.x*46.0)*0.7+seed; float sw = (sin(TIME*1.7+uv.y*5.0+ph*0.35)*0.0045 + sin(TIME*3.9+uv.y*13.0+ph)*0.0022 + gust*0.030*(0.75+0.25*sin(TIME*5.0+ph)))*below*has_hair;
	vec2 q = uv+vec2(sw, abs(sw)*0.25); float m = max(texture(hair,q).r, texture(hair,uv).r)*has_hair;
	vec2 fu = mix(uv,q,smoothstep(0.02,0.35,m));
	// lips and jaw move a touch while speaking
	float jaw = exp(-pow(distance(uv,vec2(0.53,0.47))/0.07,2.0))*talk*(0.5+0.5*sin(TIME*17.0+seed))*0.0035; fu.y -= jaw*(1.0-m);
	vec4 a = texture(TEXTURE,fu); vec4 b = texture(next_tex,fu); vec4 c = mix(a,b,mixv);
	c.rgb += vec3(0.9,0.22,0.16)*pow(max(c.r-c.b,0.0),1.5)*0.18*(0.6+0.4*sin(TIME*2.3+seed));
	COLOR = c*COLOR;
}
