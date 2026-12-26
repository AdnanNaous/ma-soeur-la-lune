shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled, ambient_light_disabled;
// the light of the room was worked out beforehand and lies on the surfaces: one picture for moon and sky, one for fire and candles. Only her lantern is counted live
uniform sampler2D cold_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D warm_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D alb_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 k = vec3(1.0);
uniform vec3 fog = vec3(0.010,0.013,0.024);
uniform float back = -3.5;
uniform float sway = 0.0;
uniform float plain = 0.0;
varying float dep;
void vertex() {
	if (sway > 0.0) {
		float drop = max(0.0,(VERTEX.y > 4.4 ? 8.0 : 3.57)-VERTEX.y);
		VERTEX.z += sway*0.022*drop*(sin(TIME*0.9+VERTEX.x*2.3)+0.5*sin(TIME*2.1+VERTEX.x*5.0+VERTEX.y));
		VERTEX.x += sway*0.012*drop*sin(TIME*0.7+VERTEX.x*3.0);
	}
	dep = (MODEL_MATRIX*vec4(VERTEX,1.0)).z;
}
vec3 open(vec3 c, float g) { return -log(max(vec3(1.0)-c,vec3(0.004)))/g; }
void fragment() {
	vec3 a = texture(alb_tex,UV).rgb;
	vec3 c = open(texture(cold_tex,UV).rgb,5.0)*k.x+open(texture(warm_tex,UV).rgb,1.1)*k.y*0.42;
	if (plain > 0.5) { a = vec3(0.16,0.17,0.22); c = vec3(0.012,0.016,0.030)*(0.5+0.5*NORMAL.y); }
	// a little of the dark air of the room lies in front of the far wall
	float f = smoothstep(0.8,back-0.3,dep);
	ALBEDO = a;
	ROUGHNESS = 1.0;
	c = c+fog*f;
	EMISSION = c/(1.0+c*0.35);
}
