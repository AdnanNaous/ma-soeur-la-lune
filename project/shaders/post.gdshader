shader_type canvas_item;
render_mode unshaded;
// the picture level 0..5 is written in front of this by Q.dress(): #define LQ 3
#ifndef LQ
#define LQ 3
#endif
uniform sampler2D world : filter_linear, repeat_disable;
uniform sampler2D b1 : filter_linear, repeat_disable;
uniform sampler2D b2 : filter_linear, repeat_disable;
uniform sampler2D rays : filter_linear, repeat_disable;
uniform sampler2D prev : filter_linear, repeat_disable;
uniform float xf = 0.0; // dissolve from the last shot of a cutscene
uniform float crt = 1.0;
uniform float bloom = 1.0;
uniform float ray = 0.7;
uniform float vig = 0.42;
uniform float grain = 0.034;
uniform float fear = 0.0;
uniform float ab = 0.0;
uniform float mem = 0.0;
uniform float drain = 0.0; // the held breath: only blood and moonlight keep their colour
uniform float sat = 1.0;
uniform float expo = 1.40;
uniform float black = 0.0;
uniform float gaze = 0.0;
uniform float burn = 0.0;
uniform float hatch = 0.0;
uniform vec2 focus = vec2(0.5,0.55);
uniform float asp = 1.777;
// rings on still water (Water.gd): place and radius of each, how strong it still is; width, seed, warmth
uniform int rip_n = 0;
uniform vec4 rip[6];
uniform vec4 rip2[6];
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
// the hand of the painter
uniform float paint = 0.7;            // strokes: 0 is a photograph
uniform vec2 mblur = vec2(0.0);       // how far the picture moved since the last frame, in uv
uniform vec3 lift = vec3(0.010,0.014,0.026); // fog lies in the blacks
uniform float lod_q = 1.0;            // 0 cheapest .. 1 everything
float h(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
// four small corners round every point; the calmest one gives the colour. Edges stay, everything between them turns into a stroke
vec3 stroke(vec2 uv, vec2 px, vec3 c){
	vec3 sum = vec3(0.0); float ws = 0.0;
	for (int i = 0; i < 4; i++) {
		vec2 d = vec2(i == 0 || i == 3 ? 1.0 : -1.0, i < 2 ? 1.0 : -1.0)*px;
		vec3 a = texture(world,uv+d*vec2(1.0,0.35)).rgb, b = texture(world,uv+d*vec2(0.35,1.0)).rgb, e = texture(world,uv+d*vec2(1.0,1.0)).rgb;
		vec3 m = (a+b+e+c)*0.25; vec3 v = (a*a+b*b+e*e+c*c)*0.25-m*m; float s = v.r+v.g+v.b; float w = 1.0/(0.00012+s*s*60.0+s*0.05); sum += m*w; ws += w;
	}
	return sum/ws;
}
void fragment(){
	vec2 uv = UV; vec2 cc = uv-0.5;
	float tube = 1.0; { float r2 = dot(cc*vec2(1.0,0.86),cc*vec2(1.0,0.86)); uv = 0.5+cc*(1.0+0.082*r2*crt)*(1.0-0.017*crt); cc = uv-0.5; vec2 q = (abs(cc)-0.5)*vec2(asp,1.0)+0.045; float sd = length(max(q,0.0))+min(max(q.x,q.y),0.0)-0.045; tube = smoothstep(0.004,-0.012,sd); } // the glass of an old screen, with round corners
	uv += cc*fear*0.012*sin(TIME*5.0)*dot(cc,cc)*4.0;
	// the picture is a surface: every ring bends what lies behind it and carries a little moonlight on its back
	vec3 glint = vec3(0.0); float trough = 0.0;
	for (int i = 0; i < rip_n; i++) {
		vec2 q = (uv-rip[i].xy)*vec2(asp,1.0); float d = length(q)+0.00001; vec2 n = q/d; float w = rip2[i].x;
		if (abs(d-rip[i].z) > w*6.2) continue;      // far from this ring: nothing is read
		float wob = (textureLod(noise_tex,n*0.11+vec2(rip2[i].y,TIME*0.03),1.0).r-0.5)*w*2.6+(textureLod(noise_tex,q*0.35+vec2(TIME*0.05,rip2[i].y),2.0).g-0.5)*w*1.6; // no ring in water is a circle
		float x = (d-rip[i].z-wob)/w;
		if (abs(x) < 4.0) {
			float e = exp(-x*x*0.42)*rip[i].w; float sl = cos(x*2.3)*e;               // slope of two or three soft waves
			uv -= n/vec2(asp,1.0)*sl*min(w*0.34,0.016);
			float li = dot(n,vec2(-0.45,-0.89))*sl; float sp = smoothstep(0.18,1.0,li);
			glint += mix(vec3(0.55,0.74,1.0),vec3(1.0,0.70,0.40),rip2[i].z)*(sp*sp*0.34+max(sin(x*2.3),0.0)*e*0.035); trough += max(-li,0.0)*0.16;
		}
	}
	cc = uv-0.5;
	float edge = smoothstep(0.30,0.80,length(cc*vec2(1.25,1.0))*1.35); vec2 px = 1.0/vec2(textureSize(world,0)); float unit = 1.0/(1080.0*px.y); // one pixel of a full HD picture
	float k = ab + fear*0.0035 + 0.0006 + 0.0008*edge; vec2 o = cc*k*2.0; vec3 c;
	float mv = length(mblur*vec2(asp,1.0));
#if LQ >= 2
	if (mv > 0.0012) { // the camera runs: the world is drawn out along its way, she stays sharper than the rest
		vec2 m = mblur*(0.45+0.75*edge)*smoothstep(0.02,0.20,length((uv-focus)*vec2(asp,1.0))); float j = h(uv+fract(TIME))-0.5; c = vec3(0.0); int n = LQ >= 4 ? 7 : 5;
		for (int i = 0; i < n; i++) { vec2 s = uv+m*((float(i)+0.5+j)/float(n)-0.5); c += texture(world,s).rgb; } c /= float(n);
	} else
#endif
#if LQ >= 3
	if (paint > 0.01) {
		vec3 c0 = texture(world,uv).rgb; c = mix(c0,stroke(uv,px*unit*(1.15+1.5*edge),c0),paint); c.r = mix(c.r,texture(world,uv+o).r,0.55); c.b = mix(c.b,texture(world,uv-o).b,0.55);
	} else
#endif
#if LQ >= 2
	{ c = vec3(texture(world,uv+o).r, texture(world,uv).g, texture(world,uv-o).b); if (paint > 0.01) { vec2 d = px*unit*(0.6+0.9*edge); c = c*0.5+(texture(world,uv+d).rgb+texture(world,uv-d).rgb)*0.25; } }
#else
	c = texture(world,uv).rgb;
#endif
	if (xf > 0.001) { vec2 pu = 0.5+cc*(1.0-0.05*(1.0-xf)); vec3 pv = texture(prev,pu).rgb; float lm = dot(pv,vec3(0.3,0.6,0.1)); float n = h(floor(uv*vec2(asp,1.0)*540.0))*0.10; float mm = smoothstep(0.0,1.0,clamp(xf*1.5-0.5+lm*0.7+n,0.0,1.0))*smoothstep(0.0,0.35,xf); c = mix(c,pv,mm); }
#if LQ <= 1
	vec3 bl = texture(b1,uv).rgb*vec3(1.30,1.18,1.18);      // the wide glow and the rays are not worked out here: their pictures are old and must not be read
#else
	vec3 g1 = texture(b1,uv).rgb, g2 = texture(b2,uv).rgb; vec3 bl = g1*vec3(0.58,0.53,0.52) + g2*vec3(0.98,0.88,0.90);
#endif
	c = mix(c,1.0-(1.0-min(c,1.0))*(1.0-min(bl*bloom,1.0)),0.45)+bl*bloom*0.62;
#if LQ >= 2
	if (ray > 0.001) c += texture(rays,uv).rgb*vec3(0.92,0.92,1.02)*ray;
#endif
	c = c*(1.0-min(trough,0.35))+glint;
	c *= expo;
	{ float mx = max(c.r,max(c.g,c.b)); float k2 = mx > 0.55 ? (0.55+(1.0-exp(-(mx-0.55)*1.35))*0.45)/mx : 1.0; c *= k2; }
	{ vec3 x = max(c,0.0)*1.05; vec3 f = (x*(2.51*x+0.03))/(x*(2.43*x+0.59)+0.14); c = mix(c,f,0.45); } // filmic shoulder
	float l = dot(c,vec3(0.25,0.6,0.15));
	c = mix(vec3(l), c, sat*1.05*(1.0-0.45*fear));
	c = mix(c, vec3(l)*vec3(0.95,0.98,1.12)+vec3(0.02,0.02,0.05), mem*0.8);
	if (drain > 0.001) { float kr = smoothstep(0.16,0.42,c.r-max(c.g,c.b)); vec3 g = vec3(l)*vec3(0.90,0.97,1.12); g = mix(g*0.72,g*1.12,smoothstep(0.10,0.50,l)); c = mix(c,mix(g,c,kr),drain); }
	c = mix(c*vec3(0.90,0.98,1.10), c, smoothstep(0.0,0.45,l));
	c += (vec3(0.016,0.022,0.052)*(1.0-smoothstep(0.0,0.30,l))+vec3(0.030,0.004,-0.012)*smoothstep(0.30,0.85,l))*(1.0-mem); // colour script: night-blue shadows, ember highlights
	c = pow(max(c,0.0), vec3(0.96,0.97,0.94)) * 1.08;
	c += lift*pow(1.0-smoothstep(0.0,0.42,l),2.0)*(1.0-0.6*mem);
	{ float lh = dot(c,vec3(0.25,0.6,0.15)); vec2 fc = UV*vec2(asp,1.0)*1080.0; float h1 = abs(fract((fc.x+fc.y)*0.155)-0.5)*2.0; float h2 = abs(fract((fc.x-fc.y)*0.155)-0.5)*2.0; float k1 = smoothstep(0.16,0.05,lh)*smoothstep(0.012,0.035,lh); float k2 = smoothstep(0.07,0.03,lh)*smoothstep(0.008,0.02,lh); c *= 1.0 - hatch*(k1*smoothstep(0.55,0.95,h1)*0.45 + k2*smoothstep(0.55,0.95,h2)*0.35); }
	if (gaze > 0.001) { vec2 gq = (uv-0.5)*vec2(asp,1.0); float gl = length(gq); float cold = smoothstep(0.04,0.22,c.b-c.r); vec3 keep = c*vec3(0.9,1.15,1.5); c = mix(c, c*vec3(1.35,0.62,0.58)+vec3(0.10,0.004,0.0)*(0.6+0.4*sin(TIME*7.0)), gaze*0.75); c += vec3(0.55,0.03,0.02)*smoothstep(0.45,1.05,gl+0.03*sin(TIME*9.0+gq.x*9.0))*gaze*(0.35+burn); c = mix(c, keep, cold*gaze); c = mix(c, vec3(dot(c,vec3(0.4,0.5,0.1)))*vec3(1.6,0.35,0.30), burn*0.5); }
	float v = smoothstep(0.35,1.05,length((uv-mix(vec2(0.5),focus,0.35))*vec2(1.15,1.0)*1.25)); c *= 1.0-v*(vig+fear*0.35);
	{ vec2 gp = floor(UV*vec2(asp,1.0)*820.0); float tt = floor(TIME*24.0)*0.137; float gn = h(gp+fract(tt)*61.0)*0.6+h(floor(gp*0.5)+fract(tt*1.7)*37.0)*0.4-0.5; float ll = dot(c,vec3(0.3,0.6,0.1)); c += gn*(grain+mem*0.03)*(0.35+1.5*sqrt(clamp(ll,0.0,1.0))*(1.0-0.55*ll)); } // grain sits in the middle tones, like on film
	c *= 1.0-crt*0.020*(0.5+0.5*sin(UV.y*1080.0*2.0944)); c *= mix(1.0,tube,crt);
	COLOR = vec4(max(c,0.0)*(1.0-black),1.0);
}
