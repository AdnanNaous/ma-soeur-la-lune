shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// a piece of night that lies under a word or a sign. Touched, moonlight runs through it in thin threads. It has no edge anywhere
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
void fragment(){
	vec2 p = (UV-0.5)*size; vec2 b = max(size*0.5-m,vec2(0.0)); float r = min(b.x,b.y); vec2 q = abs(p)-b+r;
	float d = (length(max(q,0.0))+min(max(q.x,q.y),0.0)-r)/m;                              // below 0 inside, 1 at the last trace
	vec2 w = p*0.0017+seed; float t = TIME*0.030;
	float n1 = textureLod(noise_tex,w*0.62+vec2(t,-t*0.7),2.6).r; float n2 = textureLod(noise_tex,w*1.35-vec2(t*1.4,t*0.4),2.8).g; n1 = clamp((n1-0.5)*1.5+0.5,0.0,1.0); n2 = clamp((n2-0.5)*1.5+0.5,0.0,1.0);
	float n = n1*0.62+n2*0.38;
	float body = smoothstep(1.0,-0.45,d+(n-0.5)*0.85);
	float a = body*body*night;
	vec3 c = vec3(0.008,0.012,0.028)*a+vec3(0.10,0.14,0.27)*body*(0.10+0.16*n2)*(1.0-0.4*h);
	if (h > 0.003 || u < 1.2) {
		float dt = length((UV-at)*size); float reach = smoothstep(0.0,1.0,u*2.6);
		// threads of light: the places where two slow noises agree
		float f1 = abs(n1-n2-0.02*sin(TIME*1.7)); float f2 = abs(textureLod(noise_tex,w*1.7+vec2(-t*2.6,t),2.2).b-0.5);
		float th = smoothstep(0.070,0.0,f1)*0.60+smoothstep(0.050,0.0,f2)*0.42;
		float near = exp(-pow(dt/(m*1.6+reach*max(size.x,size.y)*0.55),2.0)*1.6);
		float gl = h*(0.30+0.10*sin(TIME*3.1+seed))*body*mix(near,1.0,0.35);
		c += tint*gl+vec3(0.86,0.93,1.0)*th*body*h*near*0.55;
		// the touch itself: a soft front that runs out and is gone
		float x = dt/(30.0+u*size.x*0.9); float front = exp(-pow((x-0.92)*3.4,2.0))*exp(-u*4.2)+exp(-x*x*3.0)*exp(-u*7.0)*0.9;
		c += tint*front*smoothstep(1.05,0.2,d)*0.55;
	}
	COLOR = vec4(c*k*vc.a,clamp(a,0.0,1.0)*k*vc.a);
}
