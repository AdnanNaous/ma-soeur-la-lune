shader_type canvas_item;
render_mode unshaded;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
// things in the planes behind and in front of the street. The further away, the softer and the more air
#include "res://shaders/air.gdshaderinc"
global uniform vec2 moon_dir;
global uniform vec4 moon : source_color;
uniform vec4 fog_col : source_color = vec4(0.2,0.28,0.45,1.0);
uniform float fog = 0.5;
uniform float fog_low = 0.0;
uniform float bright = 0.6;
uniform float sway = 0.0;
uniform float lod = 0.0;
uniform vec3 tint = vec3(0.6,0.75,1.15);
uniform sampler2D nrm : hint_default_black, filter_linear_mipmap;
uniform float rim = 0.0;
uniform float blur = 0.0;
uniform float seed = 0.0;
varying flat vec4 inst;
varying vec2 lpos;
varying vec2 wpos;
void vertex(){
	lpos = VERTEX; float sc = max(0.001,length(MODEL_MATRIX[1].xy)); vec2 px = TEXTURE_PIXEL_SIZE; inst = vec4(sign(MODEL_MATRIX[0][0]+0.00001),sc,0.0,sc/max(px.y,1e-5));
	if (sway > 0.0) { vec2 m = min(vec2(46.0/sc),0.16/px); vec2 s = sign(UV-0.5); VERTEX += s*m; UV += s*m*px; lpos = VERTEX; inst.z = wind*(0.42+1.15*gust_at(MODEL_MATRIX[3].x)); }
	wpos = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy;
}
void fragment(){
	vec2 uv = UV; float cut = 1.0;
	if (sway > 0.0) { uv -= blown(uv,lpos,inst.y,inst.w,seed,inst.z,sway,inst.x)/inst.y*TEXTURE_PIXEL_SIZE; vec2 q = step(vec2(0.0),uv)*step(uv,vec2(1.0)); cut = q.x*q.y; }
	float L = lod+fog*1.1; vec4 c = textureLod(TEXTURE, uv, L);
#if LQ >= 3
	if (blur > 0.0 || (LQ >= 4 && fog > 0.35)) { vec2 b = TEXTURE_PIXEL_SIZE*max(blur,2.2); c = c*0.4+(textureLod(TEXTURE,uv+b*vec2(1.0,0.35),L)+textureLod(TEXTURE,uv+b*vec2(-0.35,1.0),L)+textureLod(TEXTURE,uv+b*vec2(-1.0,-0.35),L)+textureLod(TEXTURE,uv+b*vec2(0.35,-1.0),L))*0.15; } // the eye does not hold the edge of anything so far away
#endif
	c.a *= cut; vec3 col = c.rgb*tint*bright;
#if LQ >= 2
	if (rim > 0.0) { vec3 n = textureLod(nrm, uv, L).rgb*2.0-1.0; n.x *= inst.x; col += c.rgb*(fog_col.rgb*2.2+moon.rgb*0.10)*rim*clamp(dot(n.xy, normalize(moon_dir)),0.0,1.0); }
#endif
	float H = clamp(-lpos.y*inst.y/max(1.0,inst.w),0.0,1.0); 
#if LQ >= 3
	float w = texture(noise_tex,wpos*vec2(0.0009,0.0021)+vec2(TIME*0.010,seed)).g;
#else
	float w = 0.5;
#endif
	float f = clamp(fog + (fog_low+0.10*step(0.001,fog))*(1.0-H)*(1.0-H)*(0.45+1.1*w), 0.0, 1.0);
	COLOR = vec4(mix(col, fog_col.rgb*(0.90+0.20*w), f), c.a*COLOR.a);
}
