shader_type canvas_item;
render_mode unshaded;
// a painting seen through the dark: gone on the left where the words are, gone at every edge
void fragment(){
	vec4 c = texture(TEXTURE,UV)*COLOR; vec2 s = SCREEN_UV;
	float a = smoothstep(0.16,0.95,s.x)*smoothstep(0.0,0.34,s.y)*smoothstep(1.0,0.66,s.y);
	float l = dot(c.rgb,vec3(0.3,0.6,0.1)); c.rgb = mix(vec3(l)*vec3(0.80,0.92,1.25),c.rgb,0.45);
	COLOR = vec4(c.rgb*0.62,c.a*a*0.55);
}
