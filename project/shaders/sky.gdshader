shader_type canvas_item;
render_mode unshaded;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 top : source_color = vec4(0.008,0.010,0.022,1.0);
uniform vec4 mid : source_color = vec4(0.045,0.030,0.055,1.0);
uniform vec4 low : source_color = vec4(0.17,0.075,0.085,1.0);
uniform vec2 moon_uv = vec2(0.6,0.3);
uniform float asp = 1.777;
uniform float scroll = 0.0;
uniform float stars = 1.0;
uniform float glow = 1.0;
float hash(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void fragment(){
	vec2 uv = UV; vec3 c = mix(top.rgb, mid.rgb, smoothstep(0.0,0.55,uv.y)); c = mix(c, low.rgb, smoothstep(0.45,1.0,uv.y));
	vec2 q = vec2(uv.x*asp, uv.y); float md = distance(q, vec2(moon_uv.x*asp, moon_uv.y));
	vec2 g = q*62.0+vec2(scroll*2.0,0.0); vec2 id = floor(g); float h = hash(id); vec2 o = vec2(hash(id+3.1),hash(id+7.7))*0.7+0.15;
	float st = smoothstep(0.10,0.0,distance(fract(g),o))*step(0.90,h)*(0.5+0.5*sin(TIME*(1.0+h*3.0)+h*40.0))*smoothstep(0.75,0.1,uv.y)*smoothstep(0.12,0.4,md);
	c += vec3(0.75,0.85,1.0)*st*stars;
	c += (vec3(0.70,0.12,0.09)*exp(-md*3.4)*0.50 + vec3(1.0,0.28,0.18)*exp(-md*9.0)*0.42)*glow;
	float n = texture(noise_tex, vec2(q.x*0.30+TIME*0.0035+scroll*0.05, q.y*0.85)).r*0.62+texture(noise_tex, vec2(q.x*0.75+TIME*0.006+scroll*0.05, q.y*2.0+0.3)).g*0.38;
	float cl = smoothstep(0.50,0.82,n)*smoothstep(0.02,0.25,uv.y);
	vec3 cc = mix(mid.rgb*0.7, vec3(0.85,0.20,0.15)*0.75, exp(-md*3.0));
	c = mix(c, cc, cl*0.62*glow);
	COLOR = vec4(c,1.0);
}
