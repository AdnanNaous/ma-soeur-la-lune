shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// a piece of night that lies under a word or a sign, and it is water: its edge never holds still, it swells toward the finger, soft waves run
// out from the touch, and the moon glints on their backs. There is no line in it anywhere
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 size = vec2(300.0,120.0);
uniform float m = 40.0;       // how far the dark thins out, in pixels
uniform float h = 0.0;        // 0 at rest, 1 held or chosen
uniform float u = 9.0;        // seconds since the last touch
uniform vec2 at = vec2(0.5);  // where the finger was
uniform float k = 1.0;        // strength of all of it
uniform float night = 0.86;   // how dark the dark is
uniform float seed = 0.0;
uniform vec3 tint = vec3(0.62,0.76,1.0);
varying vec4 vc;
void vertex(){ vc = COLOR; }
float swell(vec2 p){ // the surface: two slow waves that cross. Large and soft, never a grain
	float t = TIME*0.022; vec2 w = p*0.00105+seed;
	return textureLod(noise_tex,w+vec2(t,-t*0.7),3.0).r*0.62+textureLod(noise_tex,w*1.7-vec2(t*1.3,t*0.5),3.2).g*0.38;
}
void fragment(){
	vec2 p = (UV-0.5)*size; vec2 f = (at-0.5)*size; vec2 to = p-f; float dt = length(to)+0.001; vec2 n = to/dt;
	// the touch: waves that run out and grow long. ring: their height, sl: how steep they are here
	float r = u*(210.0+m*3.0); float w = 15.0+m*0.22+u*34.0; float x = (dt-r)/w; float am = exp(-u*2.6)*smoothstep(1.5,1.1,u+0.4);
	float env = exp(-x*x*0.40)*am; float ring = cos(x*2.4)*env; float sl = sin(x*2.4)*env;
	vec2 b = max(size*0.5-m,vec2(0.0)); float br = min(b.x,b.y); vec2 q = abs(p+n*ring*m*0.16)-b+br;
	float d = (length(max(q,0.0))+min(max(q.x,q.y),0.0)-br)/m;                             // below 0 inside, 1 at the last trace
	float s0 = swell(p); float e = 9.0; vec2 g = vec2(swell(p+vec2(e,0.0))-s0,swell(p+vec2(0.0,e))-s0)*5.0*(0.55+1.1*h)+n*sl*0.62;
	float near = h*exp(-pow(dt/(m*2.1),2.0));                                              // it is higher where the finger lies
	d += (s0-0.5)*0.95-near*0.30;
	float body = smoothstep(1.0,-0.55,d); float a = body*body*night;
	vec2 l = normalize(vec2(0.55,-0.80));                                                  // where the moon stands
	float gl = dot(g,l); float up = max(gl,0.0); float rim = smoothstep(0.95,0.35,d)*smoothstep(-0.30,0.45,d); // the skin of the drop
	vec3 c = vec3(0.008,0.012,0.028)*a+vec3(0.10,0.14,0.27)*body*(0.07+0.22*s0)*(1.0-0.35*h);
	c += tint*body*(h*(0.15+0.10*sin(TIME*2.1+seed)+0.55*near)+up*up*(0.35+3.4*h)+up*0.16*h);
	c += tint*rim*body*h*(0.10+0.22*max(dot(normalize(p/size+0.0001),l),0.0));
	c += mix(tint,vec3(0.92,0.96,1.0),0.5)*body*(max(ring,0.0)*0.20+pow(max(-sl,0.0),1.5)*0.62);
	a = clamp(a-max(-ring,0.0)*0.10*body,0.0,1.0);
	COLOR = vec4(c*k*vc.a,a*k*vc.a);
}
