shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// a carpet that has been walked on by people who did not come back: torn edges, holes, a worn path in the middle, mud
uniform sampler2D alb_t : source_color, repeat_enable, filter_linear_mipmap;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.3,0.02,0.04,1.0);
uniform float half_w = 1.35;
uniform float gold = 1.0;
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){
	vec2 p = vec2(wp.x-wp.y*0.6,wp.z); vec3 n1 = texture(noise_tex,p*0.10).rgb, n2 = texture(noise_tex,p*0.47+0.2).rgb, n3 = texture(noise_tex,p*2.1).rgb;
	float e = half_w-abs(p.y); float rag = (n1.r*0.5+n2.g*0.35+n3.b*0.15); float gone = smoothstep(0.60,0.64,n1.g*0.62+n2.r*0.28+n3.r*0.10); if (e < (rag-0.34)*0.95 || gone > 0.5) discard;
	vec3 c = texture(alb_t,p*1.4).rgb*tint.rgb*(0.55+0.9*n2.b); float worn = smoothstep(0.75,0.1,abs(p.y))*smoothstep(0.30,0.62,n1.b*0.5+n2.r*0.5); c = mix(c,vec3(dot(c,vec3(0.5)))*vec3(0.75,0.62,0.58)+0.012,worn*0.75);
	float g = smoothstep(0.035,0.0,abs(e-0.20))*gold*smoothstep(0.35,0.60,n2.g+n3.r*0.2); c = mix(c,vec3(0.30,0.20,0.08),g*0.8); float br = smoothstep(0.06,0.0,e-(rag-0.34)*0.95); c *= 1.0-0.6*br; c *= 1.0-0.55*smoothstep(0.55,0.75,n1.r*0.6+n2.g*0.4);
	ALBEDO = c; ROUGHNESS = 0.95; SPECULAR = 0.12; METALLIC = 0.0; NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4((n3.r-0.5)*0.5,0.0,(n3.g-0.5)*0.5,0.0)).xyz);
}
