#ifndef LQ
#define LQ 3
#endif
// the air of the whole world: one wind, one map of moonlight, one set of tracks through the grass. Every shader of the scenery reads the same
global uniform float wind;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
global uniform sampler2D wake_tex : repeat_disable, filter_linear;   // how far anybody has pushed the air and the grass aside, along x
global uniform vec3 wake_o;                                          // left edge, one over its width, on
global uniform sampler2D land_tex : repeat_disable, filter_linear;   // along x: moonlight that gets past the roofs, height of the ground
global uniform vec3 land_o;
global uniform vec4 hazec : source_color;                            // the colour of the fog where the camera is, a: how much of it
global uniform float airq;                                           // 0 cheapest .. 1 everything
// a gust is a front that walks across the land. Trees, grass and mist feel the same one at the same place
#if LQ <= 1
float gust_at(float x){ return textureLod(noise_tex,vec2(x*0.00042+TIME*0.062,0.37),0.0).r; }
#else
float gust_at(float x){ return textureLod(noise_tex,vec2(x*0.00042+TIME*0.062,0.37),0.0).r*0.62+textureLod(noise_tex,vec2(x*0.0013+TIME*0.140,0.71),0.0).g*0.38; }
#endif
float wake_at(float x){ return (textureLod(wake_tex,vec2((x-wake_o.x)*wake_o.y,0.5),0.0).r*2.0-1.0)*wake_o.z; }
// x: moonlight, y: ground height. Shadows of roofs lie slanting on the street, so the place is shifted by the depth
#if LQ <= 2
vec2 land_at(vec2 p){ vec2 a = textureLod(land_tex,vec2((p.x-land_o.x)*land_o.y,0.5),0.0).rg; return mix(vec2(1.0,99999.0),a,step(0.5,land_o.z)); }
#else
vec2 land_at(vec2 p){ vec2 a = textureLod(land_tex,vec2((p.x-land_o.x)*land_o.y,0.5),0.0).rg; float d = clamp(p.y-a.y,-60.0,320.0); a.x = textureLod(land_tex,vec2((p.x+d*0.55-land_o.x)*land_o.y,0.5),0.0).r; return mix(vec2(1.0,99999.0),a,step(0.5,land_o.z)); }
#endif
// the air is not the same everywhere: it lies thick in some places and leaves others clear, and she walks through both
float air_at(float x){ return 0.74+1.16*smoothstep(0.30,0.72,textureLod(noise_tex,vec2(x*0.00019+0.13,0.53),0.0).b); }
// where water stands on stone. The same places for the ground and for what is mirrored in it; everything else is dry
float pool_at(vec2 p){ return smoothstep(0.52,0.62,texture(noise_tex,p*vec2(0.0011,0.0046)+vec2(0.17,0.0)).r*0.7+texture(noise_tex,p*vec2(0.0037,0.013)).g*0.3); }
// where a piece of a tree has been blown to, in world units: the trunk gives a little, boughs swing around their own time, twigs shiver.
// lp: place in the drawing measured from the foot (or from the nail it hangs on), sc: world units per pixel, hgt: height in world units, s: wind here, fx: -1 when mirrored
#if LQ <= 1
vec2 blown(vec2 uv, vec2 lp, float sc, float hgt, float seed, float s, float sway, float fx){ // small phones: trunk and boughs, no noise is read
	float H = clamp(abs(lp.y)*sc/hgt,0.0,1.1); float side = lp.x*sc; float A = sway*75.0*(3.0+min(hgt,1300.0)*0.026); float a = abs(s);
	float o = sin(TIME*1.3+seed*2.0+H*5.0+side*0.006); return vec2((s*(0.62*H*H+0.35*H)+o*0.10*H)*fx,o*(0.10+0.30*a)*sign(side+0.01)*H)*A;
}
#else
vec2 blown(vec2 uv, vec2 lp, float sc, float hgt, float seed, float s, float sway, float fx){
	float a = abs(s); float hang = step(0.0,lp.y); float H = clamp(abs(lp.y)*sc/hgt,0.0,1.1); float side = lp.x*sc; float A = sway*75.0*(3.0+min(hgt,1300.0)*0.026);
	float reach = smoothstep(8.0,260.0,abs(side))*smoothstep(0.06,0.40,H); float t = TIME;
	vec2 d = vec2(s*A*0.62*pow(H,1.7),0.0);
	vec2 ph = textureLod(noise_tex,uv*vec2(1.05,0.80)+seed*0.37,1.0).rg;
	float o1 = sin(t*(0.9+0.9*ph.r)+ph.g*15.0+seed), o2 = sin(t*(1.3+1.1*ph.g)+ph.r*17.0+seed*2.0);
	d += vec2(s*0.55+o1*(0.12+0.34*a), (o2*(0.16+0.42*a)-a*0.10)*sign(side+0.01))*A*reach;
#if LQ >= 3
	{ vec2 n = textureLod(noise_tex,uv*4.6+vec2(t*0.31,-t*0.23)+seed,0.0).gb-0.5; d += n*A*0.62*(0.25+0.75*reach)*smoothstep(0.05,0.35,H)*(0.22+0.9*a); }
#endif
	d.x *= fx; return mix(d,vec2(d.x*1.15,d.y*0.25),hang);
}
#endif
