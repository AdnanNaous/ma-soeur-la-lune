shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D src : filter_linear, repeat_disable;
uniform vec2 px; uniform float thr = 0.0; uniform vec2 dir = vec2(0.0);
void fragment(){
	vec2 uv = UV; vec3 c;
	if (dir == vec2(0.0)) {
		c = texture(src,uv+px*vec2(-1.0,-1.0)).rgb+texture(src,uv+px*vec2(1.0,-1.0)).rgb+texture(src,uv+px*vec2(-1.0,1.0)).rgb+texture(src,uv+px*vec2(1.0,1.0)).rgb; c*=0.25;
		if (thr > 0.0) { float l = max(c.r,max(c.g,c.b)); c *= smoothstep(thr*0.6, thr*1.35, l)*1.15; }
	} else {
		vec2 d = px*dir; c = texture(src,uv).rgb*0.1964; c += (texture(src,uv+d*1.4118).rgb+texture(src,uv-d*1.4118).rgb)*0.2969; c += (texture(src,uv+d*3.2941).rgb+texture(src,uv-d*3.2941).rgb)*0.0945; c += (texture(src,uv+d*5.1765).rgb+texture(src,uv-d*5.1765).rgb)*0.0104;
	}
	COLOR = vec4(c,1.0);
}
