shader_type canvas_item;
render_mode unshaded;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
global uniform float wind;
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
void fragment(){
	vec2 uv = UV; float h = 1.0-uv.y;
	uv.x -= sway*h*h*(wind*0.7+0.25*sin(TIME*1.1+h*3.0)) + sway*0.12*h*sin(TIME*2.7+uv.x*19.0+h*11.0)*(0.4+abs(wind));
	vec4 c = textureLod(TEXTURE, uv, lod);
	if (blur > 0.0) { vec2 b = TEXTURE_PIXEL_SIZE*blur; vec4 s = c*2.0; s += textureLod(TEXTURE,uv+b*vec2(1.0,0.2),lod)+textureLod(TEXTURE,uv+b*vec2(-0.9,0.5),lod)+textureLod(TEXTURE,uv+b*vec2(0.3,1.0),lod)+textureLod(TEXTURE,uv+b*vec2(-0.2,-1.0),lod)+textureLod(TEXTURE,uv+b*vec2(0.7,-0.7),lod)+textureLod(TEXTURE,uv+b*vec2(-0.7,-0.6),lod); c = s/8.0; }
	vec3 col = c.rgb*tint*bright;
#if LQ >= 2
	if (rim > 0.0) { vec3 n = texture(nrm, uv).rgb*2.0-1.0; col += c.rgb*fog_col.rgb*rim*3.0*clamp(dot(n.xy, vec2(-0.55,0.75)),0.0,1.0); }
#endif
	float f = clamp(fog + fog_low*uv.y*uv.y, 0.0, 1.0);
	COLOR = vec4(mix(col, fog_col.rgb, f), c.a)*vec4(1.0,1.0,1.0,COLOR.a);
}
