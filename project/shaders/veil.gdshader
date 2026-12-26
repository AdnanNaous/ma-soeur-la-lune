shader_type canvas_item;
render_mode unshaded;
// what the world becomes when a menu is open: out of focus, colder, further away, with slow fog between it and the words
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D src : filter_linear, repeat_disable;
uniform float a = 0.0;        // 0 the world, 1 the menu
uniform float dim = 0.70;     // how dark it gets
uniform float asp = 2.0;
uniform float left = 0.42;    // the side with the words is darker
void fragment(){
	vec2 cc = SCREEN_UV-0.5; vec2 uv = 0.5+cc*(1.0-0.045*a); vec2 q = UV*vec2(asp,1.0);
	vec3 b = texture(src,uv).rgb*0.4; for (int i=0;i<6;i++){ float t = float(i)*1.047; b += texture(src,uv+vec2(cos(t)/asp,sin(t))*0.018).rgb*0.1; }
	float l = dot(b,vec3(0.3,0.6,0.1)); b = mix(vec3(l)*vec3(0.82,0.94,1.18),b,0.62);
	float n = texture(noise_tex,q*0.34+vec2(TIME*0.006,-TIME*0.003)).r*0.6+texture(noise_tex,q*0.95-vec2(TIME*0.010,0.0)).g*0.4;
	float fog = smoothstep(0.35,0.85,n)*(0.35+0.65*UV.y);
	float side = 1.0-smoothstep(0.05,0.95,UV.x)*0.55; float v = smoothstep(0.35,1.05,length(cc*vec2(1.1,1.0)*1.3));
	vec3 c = b*(1.0-dim*mix(1.0,side,left*1.4))*(1.0-0.55*v)+vec3(0.030,0.042,0.075)*fog*0.62+vec3(0.004,0.006,0.013);
	// it goes out of focus from the edges to the middle, the way an eye does
	float k = smoothstep(0.0,1.0,a*1.6-(0.5-abs(cc.x))*0.6-(n-0.5)*0.3);
	COLOR = vec4(c,clamp(k,0.0,1.0)*COLOR.a);
}
