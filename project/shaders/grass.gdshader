shader_type canvas_item;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
#include "res://shaders/air.gdshaderinc"
global uniform float camx;
uniform float pk = 0.0;
global uniform vec4 amb : source_color;
global uniform vec4 moon : source_color;
global uniform vec4 push;
global uniform vec3 lan;
uniform float stiff = 1.0;
uniform float near = 0.0;   // 1: the row between her and the lens, darker and a little out of focus at its tips
varying vec3 alb;
varying float tip;
varying vec2 wpos;
varying float ms;
void vertex(){
	// UV.x = blade random, UV.y = 0 root .. 1 tip ; COLOR.a carries blade height/160
	vec2 wp = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; float h = UV.y*UV.y; float H = COLOR.a*160.0;
	float g = gust_at(wp.x)-0.40; float aw = abs(wind);
	float f = sin(TIME*(2.1+UV.x*2.4)+wp.x*0.021+UV.x*17.0)*0.10 + sin(TIME*6.3+UV.x*43.0)*0.05*aw;
	float swell = sin(TIME*0.9 + wp.x*0.0042)*0.5+sin(TIME*0.53 + wp.x*0.0017+1.7)*0.5; // slow wave rolling along the field
	float b = wind*(0.42+1.9*max(0.0,g)) + swell*0.18*(0.4+aw) + f + g*0.35;
	// what her legs did to it: pushed aside, and it takes a while to stand up again
	float wk = wake_at(wp.x);
	b += wk*(1.5-0.4*UV.x);
	b = clamp(b,-1.45,1.45)/stiff;
	VERTEX.x += sin(b)*H*h; VERTEX.y += (1.0-cos(b))*H*h*0.9;
	VERTEX.x += (camx-wp.x)*pk;
	tip = UV.y; wpos = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; ms = land_at(wpos).x;
}
void fragment(){
	alb = COLOR.rgb*(0.25+0.95*tip); NORMAL_MAP = vec3(0.5,0.75,0.9);
	// dark at the root and melting into the soil, moonlight shining through the thin tips
	vec3 g = alb*amb.rgb*0.95 + COLOR.rgb*moon.rgb*pow(tip,2.0)*1.05*mix(0.35,1.15,ms);
	float d = distance(wpos,lan.xy); g += COLOR.rgb*vec3(1.0,0.46,0.18)*lan.z*exp(-d*d/21000.0)*tip*0.55; // the lantern shines through the blades in front of it
	g *= mix(0.30,1.0,smoothstep(0.0,0.45,tip)); g = mix(g,g*vec3(0.42,0.46,0.56),near);
	COLOR = vec4(g, smoothstep(0.02,0.30,tip)*mix(1.0,mix(0.72,0.45,near),smoothstep(0.55,1.0,tip)));
}
void light(){ LIGHT = vec4(LIGHT_COLOR.rgb*LIGHT_ENERGY*alb*1.05*(1.0-0.5*near), LIGHT_COLOR.a); }
