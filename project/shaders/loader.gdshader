shader_type canvas_item;
render_mode unshaded;
// the glass in front of a loading scene, and the way it comes and goes: it gathers out of fog and thins into the world
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 fogc : source_color = vec4(0.07,0.095,0.15,1.0);
uniform float gather = 1.0;  // 0: nothing yet, 1: the scene stands
uniform float melt = 0.0;    // 0: the scene stands, 1: only the world is left
uniform float asp = 2.0;
uniform float crt = 1.0;
uniform float bright = 1.0;
float h(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
void fragment(){
	vec2 cc = UV-0.5; vec2 uv = 0.5+cc*(1.0+0.052*dot(cc*vec2(1.0,0.86),cc*vec2(1.0,0.86))*crt)*(1.0-0.010*crt);
	vec2 q = UV*vec2(asp,1.0);
	float n = texture(noise_tex,q*0.42+vec2(TIME*0.013,-TIME*0.006)).r*0.60+texture(noise_tex,q*1.15-vec2(TIME*0.021,0.0)).g*0.40;
	n = smoothstep(0.22,0.78,n);
	float away = melt+(1.0-gather);
	uv += (vec2(n,texture(noise_tex,q*0.9).b)-0.5)*0.035*away;
	vec3 c = texture(TEXTURE,uv).rgb;
	// light spills over: a wide soft glow from what is bright
	vec3 g = vec3(0.0); for (int i=0;i<10;i++){ float a = float(i)*2.4; float r = 0.006+0.0052*float(i); vec3 s = texture(TEXTURE,uv+vec2(cos(a)/asp,sin(a))*r).rgb; g += max(s-0.42,0.0); }
	c += g*0.085;
	float l = dot(c,vec3(0.25,0.6,0.15)); c += vec3(0.008,0.012,0.028)*(1.0-smoothstep(0.0,0.25,l));
	float v = smoothstep(0.30,1.02,length(cc*vec2(1.12,1.0)*1.25)); c *= 1.0-v*0.50;
	c += (h(uv+fract(TIME*0.37))-0.5)*0.024;
	c *= 1.0-crt*0.020*(0.5+0.5*sin(UV.y*1080.0*2.0944)); vec2 e = 0.5-abs(uv-0.5); c *= mix(1.0,smoothstep(0.0,0.006,min(e.x,e.y)),crt);
	c *= bright;
	vec3 fog = fogc.rgb*(0.55+0.95*n)*(0.8+0.5*UV.y);
	// going: the picture sinks into the fog, then the fog itself opens
	float f = smoothstep(0.0,0.62,melt*1.25+(n-0.5)*0.55*step(0.001,melt)); float a = 1.0-smoothstep(0.40,1.0,melt*1.02+(0.5-n)*0.55*smoothstep(0.0,0.2,melt));
	c = mix(c,fog,f*0.92);
	// coming: out of the dark, through the same fog
	float b = smoothstep(0.0,1.0,gather*1.7-n*0.7); c = mix(fog*0.95*smoothstep(0.0,0.4,gather),c,b); a *= gather >= 1.0 ? 1.0 : smoothstep(0.0,1.0,gather*2.6-n*0.9*(1.0-gather));   // fog closes in patches before anything stands in it
	COLOR = vec4(c,a*COLOR.a);
}
