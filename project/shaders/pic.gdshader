shader_type canvas_item;
render_mode unshaded;
// one layer of a painted scene. It comes up through the paper like ink, and then it keeps breathing
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float rv = 1.0;
uniform float idx = 0.0;
uniform float water = 0.0;
uniform float seed = 0.0;
void fragment(){
	vec2 uv = UV; float up = 1.0-uv.y;
	if (idx > 0.5) { uv.x += sin(TIME*0.85+uv.y*3.6+seed)*0.0013*up*idx; uv.y += sin(TIME*1.15+seed)*0.0011*up; }
	uv += water*vec2(sin(TIME*0.7+uv.y*11.0+seed),cos(TIME*0.55+uv.x*9.0))*0.0034*(0.4+idx);
	vec4 c = texture(TEXTURE,uv);
	float l = dot(c.rgb,vec3(0.3,0.55,0.15));
	c.rgb *= 1.0+smoothstep(0.72,0.95,l)*0.13*sin(TIME*1.6+uv.x*5.0+seed);
	float n = texture(noise_tex,UV*vec2(1.7,1.0)+seed*0.13).r*0.62+texture(noise_tex,UV*vec2(5.0,3.0)).g*0.18+distance(UV,vec2(0.5,0.55))*0.34;
	float f = rv*1.42-n; float k = smoothstep(0.0,0.20,f);
	c.rgb = mix(c.rgb*0.25+vec3(0.10,0.15,0.27)*(1.0-smoothstep(0.0,0.10,abs(f-0.10))),c.rgb,smoothstep(0.10,0.42,f));
	c.a *= k;
	COLOR = c*COLOR;
}
