shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// old stone and old wood: every block has its own tone, water has run down it, moss sits where it is wet, cracks go through it, dust lies on top
uniform sampler2D alb_t : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D nrm_t : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rgh_t : hint_default_white, repeat_enable, filter_linear_mipmap;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
global uniform float airq;
uniform vec4 tint : source_color = vec4(1.0);
uniform float sc = 0.5;
uniform float rough = 1.0;
uniform float bump = 1.0;
uniform float old = 1.0;     // 0 new .. 1 nobody has cleaned here for nine nights and ninety years
uniform float moss = 0.6;
uniform float wet = 0.5;
uniform float wood = 0.0;
uniform float local = 0.0;   // 1: the pattern turns with the thing
varying vec3 wp;
varying vec3 wn;
void vertex(){ wp = mix((MODEL_MATRIX*vec4(VERTEX,1.0)).xyz,VERTEX,local); wn = mix(normalize((MODEL_MATRIX*vec4(NORMAL,0.0)).xyz),NORMAL,local); }
float crackline(vec2 p){ // the border between two cells of a broken plane
	vec2 w = (texture(noise_tex,p*0.31).rg-0.5)*0.55; p += w; vec2 i = floor(p), f = fract(p); float a = 9.0, b = 9.0;
	for (int y=-1;y<=1;y++) for (int x=-1;x<=1;x++) { vec2 g = vec2(float(x),float(y)); vec2 o = fract(sin(vec2(dot(i+g,vec2(127.1,311.7)),dot(i+g,vec2(269.5,183.3))))*43758.5453); float d = length(g+o-f); if (d < a) { b = a; a = d; } else if (d < b) b = d; }
	return b-a;
}
void fragment(){
	vec3 an = abs(normalize(wn)); vec2 uv; vec3 T, B;
	if (an.y > an.x && an.y > an.z) { uv = wp.xz; T = vec3(1.0,0.0,0.0); B = vec3(0.0,0.0,1.0); } else if (an.x > an.z) { uv = vec2(wp.z,-wp.y); T = vec3(0.0,0.0,1.0); B = vec3(0.0,-1.0,0.0); } else { uv = vec2(wp.x,-wp.y); T = vec3(1.0,0.0,0.0); B = vec3(0.0,-1.0,0.0); }
	float top = smoothstep(0.55,0.9,wn.y); vec3 n1 = texture(noise_tex,uv*0.071).rgb, n2 = texture(noise_tex,uv*0.27+0.3).rgb, n3 = texture(noise_tex,uv*0.93).rgb;
	vec3 c = texture(alb_t,uv*sc).rgb*tint.rgb; vec3 nm = texture(nrm_t,uv*sc).rgb*2.0-1.0; float r = texture(rgh_t,uv*sc).r*rough;
	c *= 0.70+0.62*(n1.r*0.6+n2.g*0.4);                                                         // no two blocks burnt the same
	float run = smoothstep(0.50,0.74,texture(noise_tex,vec2(uv.x*0.33,uv.y*0.028)).b*0.62+n2.r*0.38)*(1.0-top)*(1.0-wood*0.6); c *= 1.0-0.50*run*old; r = mix(r,0.34,run*wet);   // where the water comes down
	float gr = smoothstep(0.52,0.70,n1.g*0.45+n2.b*0.35+n3.r*0.20+run*0.10)*moss*(1.0-wood); vec3 mc = mix(vec3(0.030,0.044,0.026),vec3(0.075,0.092,0.045),n3.g); c = mix(c,mc,gr*0.80); r = mix(r,0.95,gr); nm.xy *= 1.0-0.4*gr;
	float du = top*smoothstep(0.35,0.70,n2.g*0.6+n3.b*0.4); c = mix(c,vec3(0.17,0.165,0.17),du*0.34*old);                                                                    // dust
	if (airq > 0.3 && old > 0.0) { float cr = crackline(uv*0.42); float on = smoothstep(0.50,0.66,n1.b*0.7+n2.r*0.3); float k = smoothstep(0.030,0.004,cr)*on*old; c *= 1.0-0.86*k; nm.xy += (n3.rg-0.5)*k*1.2; }
	float ch = smoothstep(0.66,0.74,n2.b*0.55+n3.r*0.45)*old*(1.0-wood); c = mix(c,c*1.55+0.012,ch*0.55); nm.xy += (texture(noise_tex,uv*2.7).rg-0.5)*ch*1.1;                                                                                            // chipped faces show the pale inside
	nm.xy *= bump; vec3 N = normalize(T*nm.x-B*nm.y+wn*max(0.2,nm.z)); if (local > 0.5) N = normalize((MODEL_MATRIX*vec4(N,0.0)).xyz); NORMAL = normalize((VIEW_MATRIX*vec4(N,0.0)).xyz);
	ALBEDO = c; ROUGHNESS = clamp(r,0.12,1.0); SPECULAR = 0.42; AO = mix(1.0,0.72,run*0.5);
}
