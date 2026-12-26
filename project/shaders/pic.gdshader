shader_type canvas_item;
render_mode unshaded;
// one film of the story. Its lights come through first, its dark last
uniform float rv = 1.0;
void fragment(){
	vec3 f = texture(TEXTURE,UV).rgb; float l = dot(f,vec3(0.3,0.55,0.15)); float e = rv*1.5-(1.0-smoothstep(0.0,0.7,l))*0.5;
	f += (fract(sin(dot(FRAGCOORD.xy+fract(TIME)*61.0,vec2(12.9898,78.233)))*43758.5453)-0.5)/160.0;      // no steps in the fog
	COLOR = vec4(max(f,0.0),smoothstep(0.0,1.0,clamp(e,0.0,1.0)))*COLOR;
}
