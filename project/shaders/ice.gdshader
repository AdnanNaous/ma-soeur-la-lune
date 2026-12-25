shader_type canvas_item;
render_mode unshaded;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float line_uv = 0.5;
uniform vec4 deep : source_color = vec4(0.016,0.028,0.055,1.0);
uniform float crack = 0.0;
uniform float wd = 1000.0; uniform vec2 cut = vec2(1.0);
varying vec2 wpos;
void vertex(){ wpos=(MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; }
void fragment(){
	float d = UV.y;
	float n = texture(noise_tex, vec2(wpos.x*0.0012, d*0.9)).r-0.5; float n2 = texture(noise_tex, vec2(wpos.x*0.006+TIME*0.004, d*3.5)).g-0.5;
	vec2 suv = SCREEN_UV; float ly = suv.y + d*0.0; 
	vec2 r = vec2(suv.x + n2*0.010*(0.3+d), 0.0);
	float px = SCREEN_PIXEL_SIZE.y; float h = d/fwidth(d)*px; 
	r.y = suv.y - 2.0*h*1.15 - n*0.03*d;
	vec3 ref = textureLod(scr, vec2(r.x, max(0.002,r.y)), 1.0+3.0*d).rgb;
	float fr = mix(0.80,0.30,d);
	vec3 c = mix(deep.rgb, ref*vec3(0.88,0.88,0.98), fr);
	float ck = texture(noise_tex, vec2(wpos.x*0.0021,d*1.3)+n*0.06).b; float line = smoothstep(0.018,0.0,abs(ck-0.5));
	float ck2 = texture(noise_tex, vec2(wpos.x*0.0052,d*2.6)+0.4).b; line += 0.6*smoothstep(0.014,0.0,abs(ck2-0.5));
	c += vec3(0.55,0.42,0.50)*line*(0.16+0.55*crack);
	c += vec3(0.45,0.30,0.38)*smoothstep(0.52,0.9,texture(noise_tex, vec2(wpos.x*0.0009,d*1.1)).g)*0.16;
	c += vec3(0.85,0.45,0.42)*smoothstep(0.035,0.0,d)*0.35;
	c = mix(c, deep.rgb*0.55, smoothstep(0.42,0.95,d));
	float jag = 34.0*texture(noise_tex, vec2(d*1.9,wd*0.013)).r+16.0*texture(noise_tex, vec2(d*7.0,wd*0.031)).g+d*46.0; float el = mix(1000.0,UV.x*wd-jag,cut.x); float er = mix(1000.0,(1.0-UV.x)*wd-jag,cut.y); float ed = min(el,er); // broken lip
	c += vec3(0.75,0.45,0.48)*smoothstep(12.0,0.0,ed)*(1.0-d)*0.8;
	COLOR = vec4(c, smoothstep(0.0,2.5,ed));
}
