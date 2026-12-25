shader_type canvas_item;
render_mode unshaded;
// round lights become one black liquid: whatever is brighter than a threshold is inside it
global uniform vec4 moon : source_color;
global uniform vec4 amb : source_color;
global uniform vec2 moon_dir;
global uniform vec3 lan;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec2 wpos;
void vertex(){ wpos = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; }
float f(sampler2D t, vec2 u){ return texture(t,u).r; }
void fragment(){
	vec2 px = TEXTURE_PIXEL_SIZE; float c = f(TEXTURE,UV);
	vec2 g = vec2(f(TEXTURE,UV+vec2(px.x*1.5,0.0))-f(TEXTURE,UV-vec2(px.x*1.5,0.0)), f(TEXTURE,UV+vec2(0.0,px.y*1.5))-f(TEXTURE,UV-vec2(0.0,px.y*1.5)));
	float a = smoothstep(0.30,0.40,c); float deep = smoothstep(0.34,0.95,c);
	vec3 n = normalize(vec3(-g*2.6,0.16+deep*0.9)); n.xy = -n.xy*-1.0;
	vec3 m = normalize(vec3(moon_dir.x,-moon_dir.y,0.55));
	float rim = (1.0-deep)*a; float lit = max(0.0,dot(n.xy,normalize(vec2(moon_dir.x,-moon_dir.y))));
	float sp = pow(max(0.0,dot(n,normalize(m+vec3(0.0,0.0,1.0)))),40.0);
	float flow = texture(noise_tex,wpos*0.006+vec2(0.0,-TIME*0.35)).r;
	vec3 col = vec3(0.006,0.008,0.018)+amb.rgb*0.05*flow;
	col += (moon.rgb*0.55+vec3(0.10,0.16,0.30))*rim*(0.16+0.95*lit*lit);
	col += (moon.rgb*0.6+vec3(0.35,0.45,0.62))*sp*0.75;
	vec2 ld = lan.xy-wpos; float dl = length(ld); col += vec3(1.0,0.50,0.20)*lan.z*exp(-dl*dl/26000.0)*max(0.0,dot(n.xy,ld/max(dl,1.0)))*0.55*rim*2.0;
	COLOR = vec4(col, a*mix(0.80,0.97,deep)*COLOR.a);
}
