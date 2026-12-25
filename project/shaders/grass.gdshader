shader_type canvas_item;
global uniform float wind;
global uniform float camx;
uniform float pk = 0.0;
global uniform vec4 amb : source_color;
global uniform vec4 moon : source_color;
global uniform vec4 push;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float stiff = 1.0;
varying vec3 alb;
varying float tip;
void vertex(){
	// UV.x = blade random, UV.y = 0 root .. 1 tip ; COLOR.a carries blade height/160
	vec2 wp = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; float h = UV.y*UV.y; float H = COLOR.a*160.0;
	float g = textureLod(noise_tex, vec2(wp.x*0.00055-TIME*0.10, 0.37), 0.0).r-0.42; // travelling gust front
	float f = sin(TIME*(2.1+UV.x*2.4)+wp.x*0.021+UV.x*17.0)*0.10 + sin(TIME*6.3+UV.x*43.0)*0.035*abs(wind);
	float swell = sin(TIME*0.9 - wp.x*0.0042)*0.5+sin(TIME*0.53 - wp.x*0.0017+1.7)*0.5; // slow wave rolling along the field
	float b = wind*0.42 + g*1.15*(0.35+abs(wind)) + swell*0.20*(0.4+abs(wind)) + f;
	vec2 d = wp - push.xy; float r = 1.0-smoothstep(0.0, push.w+1.0, length(d*vec2(1.0,0.55)));
	b += sign(d.x+0.001)*r*1.25 + push.z*r*0.9;
	b = clamp(b,-1.35,1.35)/stiff;
	VERTEX.x += sin(b)*H*h; VERTEX.y += (1.0-cos(b))*H*h*0.9;
	VERTEX.x += (camx-wp.x)*pk;
	tip = UV.y;
}
void fragment(){
	alb = COLOR.rgb*(0.25+0.95*tip); NORMAL_MAP = vec3(0.5,0.75,0.9);
	// dark at the root and melting into the soil, moonlight shining through the thin tips
	vec3 g = alb*amb.rgb*0.95 + COLOR.rgb*moon.rgb*pow(tip,2.0)*0.95;
	COLOR = vec4(g*mix(0.30,1.0,smoothstep(0.0,0.45,tip)), smoothstep(0.02,0.30,tip)*mix(1.0,0.72,smoothstep(0.7,1.0,tip)));
}
void light(){ LIGHT = vec4(LIGHT_COLOR.rgb*LIGHT_ENERGY*alb*1.05, LIGHT_COLOR.a); }
