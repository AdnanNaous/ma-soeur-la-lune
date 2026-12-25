shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D src : filter_linear, repeat_disable;
uniform vec2 moon_uv = vec2(0.6,0.3);
uniform float len = 0.55;
void fragment(){
	vec2 uv = UV; vec2 d = (moon_uv-uv)*len/20.0; vec3 c = vec3(0.0); float w = 1.0; float s = 0.0;
	uv += d*fract(sin(dot(FRAGCOORD.xy,vec2(12.9898,78.233)))*43758.5453);
	for (int i=0;i<20;i++){ { vec3 q = texture(src, uv).rgb; q *= smoothstep(0.30,0.95,max(q.r,q.b))*smoothstep(0.34,0.14,length((uv-moon_uv)*vec2(1.78,1.0))); c += q*w; } s += w; w *= 0.94; uv += d; }
	COLOR = vec4(c/s,1.0);
}
