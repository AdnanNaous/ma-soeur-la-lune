shader_type canvas_item;
render_mode unshaded;
// what the body feels, at the rim of the eye: a blow is a dark red breath that is gone again, a weak heart lets the night come closer
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float hurt = 0.0;
uniform float weak = 0.0;     // 0..1, breathes with the heart
uniform float asp = 2.0;
uniform vec4 sense = vec4(0.0); // x: light from the left, y: from the right, z: how warm it is, w: how high it is on the screen
void fragment(){
	vec2 cc = UV-0.5; vec2 q = UV*vec2(asp,1.0);
	float n = texture(noise_tex,q*0.55+vec2(TIME*0.018,-TIME*0.011)).r*0.6+texture(noise_tex,q*1.7-vec2(TIME*0.03,TIME*0.012)).g*0.4;
	float d = length(cc*vec2(1.10,1.0)*vec2(1.0,1.06))*1.42+(n-0.5)*0.34;
	float h = hurt*smoothstep(0.62,1.12,d+hurt*0.10);
	float w = weak*smoothstep(0.50,1.05,d+weak*0.10);
	vec3 c = vec3(0.004,0.005,0.012)*w; float a = w*0.86;
	c = mix(c,vec3(0.20,0.012,0.016)*(0.55+0.7*n),h*0.9); a = max(a,h*0.72);
	float sy = exp(-pow((UV.y-sense.w)/0.26,2.0));
	float s = (sense.x*exp(-UV.x*asp*5.0)+sense.y*exp(-(1.0-UV.x)*asp*5.0))*sy*(0.55+0.75*n);
	vec3 lc = mix(vec3(0.46,0.62,1.0),vec3(1.0,0.36,0.24),sense.z);
	vec3 oc = c*a+lc*s*0.75; float oa = clamp(a+s*0.55,0.0,1.0);
	COLOR = vec4(oc/max(oa,0.001),oa*COLOR.a);
}
