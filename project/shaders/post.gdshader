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
uniform float grain = 0.022;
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
uniform vec2 wave_c = vec2(0.5); uniform float wave_r = 0.0; uniform float wave_a = 0.0; uniform float asp = 1.777;
uniform vec2 mb = vec2(0.0); // how far the picture ran while the shutter was open
float h(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
void fragment(){
	vec2 uv = UV; vec2 cc = uv-0.5;
	vec2 tube = vec2(1.0); { float r2 = dot(cc*vec2(1.0,0.86),cc*vec2(1.0,0.86)); uv = 0.5+cc*(1.0+0.052*r2*crt)*(1.0-0.010*crt); cc = uv-0.5; tube = 0.5-abs(cc); } // the glass of an old screen, bent by a hair
	uv += cc*fear*0.012*sin(TIME*5.0)*dot(cc,cc)*4.0;
	if (wave_a > 0.001) { vec2 q=(uv-wave_c)*vec2(asp,1.0); float d=length(q); float w=smoothstep(0.10,0.0,abs(d-wave_r)); uv -= normalize(q+1e-5)/vec2(asp,1.0)*w*wave_a*0.035; }
	float k = ab + fear*0.0035 + 0.0006; vec2 o = cc*k*2.0;
#if LQ >= 2
	vec3 c = vec3(texture(world,uv+o).r, texture(world,uv).g, texture(world,uv-o).b);
	if (dot(mb,mb) > 1e-9) { // she stays sharp, the world runs past her: a few more looks along the way it moved
#if LQ == 2
		const int N = 4;
#elif LQ == 3
		const int N = 6;
#elif LQ == 4
		const int N = 8;
#else
		const int N = 12;
#endif
		float run = smoothstep(0.10,0.50,length((uv-focus)*vec2(asp,1.0))); float j = h(uv+fract(TIME))-0.5; vec3 m = vec3(0.0);
		for (int i = 0; i < N; i++) m += texture(world,uv+mb*run*((float(i)+0.5+j)/float(N)-0.5)).rgb;
		c = mix(c,m/float(N),smoothstep(0.0,0.25,run));
	}
#else
	vec3 c = texture(world,uv).rgb; // one look is enough for a small picture
	if (k > 0.002) c.r = texture(world,uv+o).r;
#endif
	if (xf > 0.001) { vec2 pu = 0.5+cc*(1.0-0.05*(1.0-xf)); vec3 pv = texture(prev,pu).rgb; float lm = dot(pv,vec3(0.3,0.6,0.1)); float n = h(floor(uv*vec2(asp,1.0)*540.0))*0.10; float mm = smoothstep(0.0,1.0,clamp(xf*1.5-0.5+lm*0.7+n,0.0,1.0))*smoothstep(0.0,0.35,xf); c = mix(c,pv,mm); }
#if LQ >= 2
	vec3 bl = texture(b1,uv).rgb*0.55 + texture(b2,uv).rgb*0.85;
	c += texture(rays,uv).rgb*vec3(0.92,0.92,1.02)*ray;
#else
	vec3 bl = texture(b1,uv).rgb*1.15;
#endif
	c += bl*bloom;
	c *= expo;
	{ float mx = max(c.r,max(c.g,c.b)); float k = mx > 0.55 ? (0.55+(1.0-exp(-(mx-0.55)*1.35))*0.45)/mx : 1.0; c *= k; }
	{ vec3 x = max(c,0.0)*1.05; vec3 f = (x*(2.51*x+0.03))/(x*(2.43*x+0.59)+0.14); c = mix(c,f,0.45); } // filmic shoulder
	float l = dot(c,vec3(0.25,0.6,0.15));
	c = mix(vec3(l), c, sat*1.05*(1.0-0.45*fear));
	c = mix(c, vec3(l)*vec3(0.95,0.98,1.12)+vec3(0.02,0.02,0.05), mem*0.8);
	if (drain > 0.001) { float kr = smoothstep(0.16,0.42,c.r-max(c.g,c.b)); vec3 g = vec3(l)*vec3(0.90,0.97,1.12); g = mix(g*0.72,g*1.12,smoothstep(0.10,0.50,l)); c = mix(c,mix(g,c,kr),drain); }
	c = mix(c*vec3(0.90,0.98,1.10), c, smoothstep(0.0,0.45,l));
	c += (vec3(0.016,0.022,0.052)*(1.0-smoothstep(0.0,0.30,l))+vec3(0.030,0.004,-0.012)*smoothstep(0.30,0.85,l))*(1.0-mem); // colour script: night-blue shadows, ember highlights
	c = pow(max(c,0.0), vec3(0.96,0.97,0.94)) * 1.08;
	{ float lh = dot(c,vec3(0.25,0.6,0.15)); vec2 fc = UV*vec2(asp,1.0)*1080.0; float h1 = abs(fract((fc.x+fc.y)*0.155)-0.5)*2.0; float h2 = abs(fract((fc.x-fc.y)*0.155)-0.5)*2.0; float k1 = smoothstep(0.16,0.05,lh)*smoothstep(0.012,0.035,lh); float k2 = smoothstep(0.07,0.03,lh)*smoothstep(0.008,0.02,lh); c *= 1.0 - hatch*(k1*smoothstep(0.55,0.95,h1)*0.45 + k2*smoothstep(0.55,0.95,h2)*0.35); }
	if (gaze > 0.001) { vec2 gq = (uv-0.5)*vec2(asp,1.0); float gl = length(gq); float cold = smoothstep(0.04,0.22,c.b-c.r); vec3 keep = c*vec3(0.9,1.15,1.5); c = mix(c, c*vec3(1.35,0.62,0.58)+vec3(0.10,0.004,0.0)*(0.6+0.4*sin(TIME*7.0)), gaze*0.75); c += vec3(0.55,0.03,0.02)*smoothstep(0.45,1.05,gl+0.03*sin(TIME*9.0+gq.x*9.0))*gaze*(0.35+burn); c = mix(c, keep, cold*gaze); c = mix(c, vec3(dot(c,vec3(0.4,0.5,0.1)))*vec3(1.6,0.35,0.30), burn*0.5); }
	float v = smoothstep(0.35,1.05,length((uv-mix(vec2(0.5),focus,0.35))*vec2(1.15,1.0)*1.25)); c *= 1.0-v*(vig+fear*0.35);
	c += (h(uv+fract(TIME*0.37))-0.5)*(grain+mem*0.03);
	c *= 1.0-crt*0.020*(0.5+0.5*sin(UV.y*1080.0*2.0944)); c *= mix(1.0,smoothstep(0.0,0.006,min(tube.x,tube.y)),crt);
	COLOR = vec4(c*(1.0-black),1.0);
}
