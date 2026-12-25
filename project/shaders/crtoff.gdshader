shader_type canvas_item;
render_mode unshaded;
// an old television being switched off: the picture folds to a line, the line to a point, the point goes out
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear;
uniform float t = 0.0;
float h(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
void fragment(){
	vec2 q = SCREEN_UV-0.5; float asp = SCREEN_PIXEL_SIZE.y/SCREEN_PIXEL_SIZE.x;
	float a = smoothstep(0.06,0.42,t); float b = smoothstep(0.42,0.74,t); a = 1.0-pow(1.0-a,3.0); b = 1.0-pow(1.0-b,2.4);
	vec2 s = vec2(mix(1.0,0.004,b),mix(1.0,0.0035,a)); vec2 p = q/s;
	float in_ = step(abs(p.x),0.5)*step(abs(p.y),0.5);
	vec2 cv = p*(1.0+dot(p,p)*0.10*smoothstep(0.0,0.05,t)); cv.x += (h(vec2(floor(cv.y*220.0),floor(TIME*50.0)))-0.5)*0.03*smoothstep(0.0,0.04,t)*(1.0-a);
	float ca = 0.004*smoothstep(0.0,0.05,t); vec3 c = vec3(texture(scr,cv+0.5+vec2(ca,0.0)).r,texture(scr,cv+0.5).g,texture(scr,cv+0.5-vec2(ca,0.0)).b);
	c *= 0.80+0.20*sin(cv.y*900.0); c = mix(c,vec3(0.92,0.97,1.0),a*0.92)*(1.0+a*2.2);
	float ln = exp(-abs(q.y)/0.006)*step(abs(q.x),0.5*s.x+0.002)*a; vec2 d = q*vec2(asp,1.0); float dot_ = exp(-dot(d,d)/0.00045)*b;
	float out_ = 1.0-smoothstep(0.76,1.0,t);
	COLOR = vec4((c*in_+vec3(0.80,0.90,1.0)*ln*0.7*(1.0-b)+vec3(0.90,0.96,1.0)*dot_*1.6)*out_,1.0);
}
