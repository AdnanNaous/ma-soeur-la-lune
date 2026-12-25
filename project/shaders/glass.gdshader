shader_type canvas_item;
render_mode unshaded;
uniform sampler2D src : filter_linear, repeat_disable;
uniform vec4 tint : source_color = vec4(0.03,0.045,0.10,0.78);
uniform float radius = 26.0;
uniform vec2 size = vec2(400.0,300.0);
uniform vec4 line : source_color = vec4(0.72,0.80,1.0,0.35);
uniform float glow = 0.0;
varying vec2 lp;
void vertex(){ lp = UV; }
float sd(vec2 p, vec2 b, float r){ vec2 q=abs(p)-b+r; return min(max(q.x,q.y),0.0)+length(max(q,0.0))-r; }
void fragment(){
	vec2 p = (lp-0.5)*size; float d = sd(p, size*0.5-3.0, radius);
	vec3 b = texture(src, SCREEN_UV).rgb; vec3 c = mix(b, tint.rgb, tint.a); c += vec3(0.05,0.07,0.13)*(1.0-lp.y)*0.6;
	float a = smoothstep(1.0,-1.0,d); float ln = smoothstep(1.6,0.2,abs(d+1.6)); float ln2 = smoothstep(1.2,0.1,abs(d+11.0))*0.45;
	c = mix(c, line.rgb, (ln+ln2)*line.a*(0.65+0.35*(1.0-lp.y))); c += line.rgb*glow*smoothstep(-60.0,0.0,d)*0.35;
	COLOR = vec4(c, a*COLOR.a);
}
