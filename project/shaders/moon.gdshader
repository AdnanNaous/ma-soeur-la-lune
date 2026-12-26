shader_type canvas_item;
render_mode unshaded;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
#include "res://shaders/air.gdshaderinc"
uniform float red = 0.2; // white before the ice broke and after the end; red in all nine nights
void fragment(){
	vec2 p = (UV-0.5)*2.0/0.952; float r = length(p); float z = sqrt(max(0.0,1.0-r*r));
	vec4 c = textureLod(TEXTURE, UV, 0.6); vec4 w = textureLod(TEXTURE, UV, 4.0); // the map itself and what is left of it when the eyes are wet
	float l = mix(dot(c.rgb,vec3(0.62,0.28,0.10)),dot(w.rgb,vec3(0.62,0.28,0.10)),0.35); l = clamp(l*1.15,0.0,1.0);
	float limb = 0.30+0.70*pow(z,0.55);
	// ember, not paint: nearly black seas, a coal red body, and only the highest ground is warm and pale
	vec3 rd = mix(vec3(0.070,0.006,0.012),vec3(0.50,0.045,0.030),smoothstep(0.08,0.42,l)); rd = mix(rd,vec3(0.98,0.27,0.12),smoothstep(0.34,0.72,l)); rd = mix(rd,vec3(1.0,0.66,0.44),smoothstep(0.62,1.0,l)*0.75);
	rd = mix(rd,rd*vec3(0.62,0.35,0.50),smoothstep(0.55,1.0,r)); // the rim goes out like a coal
	vec3 bone = pow(vec3(l),vec3(0.86))*vec3(1.10,1.17,1.32);
	vec3 m = mix(bone,rd,smoothstep(0.10,0.72,red))*limb*mix(1.0,0.60,red)*(1.0+0.035*sin(TIME*0.7));
	// thin cloud goes over it, quicker than the sky behind
	float n = texture(noise_tex, vec2(UV.x*0.42+TIME*0.0065, UV.y*0.95)).r*0.58+texture(noise_tex, vec2(UV.x*1.1+TIME*0.0115, UV.y*2.6)).g*0.42; float cl = smoothstep(0.46,0.80,n);
	vec3 veil = mix(vec3(0.075,0.100,0.17),vec3(0.115,0.030,0.050),red); m = mix(m,veil+m*0.30,cl*0.62);
	float low = smoothstep(0.35,1.0,UV.y); m = mix(m,m*0.62+veil*0.5,low*0.55); // the haze of the land drinks its lower half
	COLOR = vec4(m, smoothstep(1.0,0.955,r)*COLOR.a);
}
