shader_type canvas_item;
render_mode unshaded;
// one film of the story. Its lights come through first, its dark last.
// The films lie above the lens of the game (post.gdshader), so they bring their own: bent glass, round corners, darker edges, grain
uniform float rv = 1.0;
uniform float crt = 1.0;
uniform float asp = 1.777;
varying vec4 vc;
float h(vec2 p){ return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453); }
void vertex(){ vc = COLOR; }      // in fragment() COLOR already holds the texture: multiplying by it again would square the picture
void fragment(){
	vec2 cc = SCREEN_UV-0.5; float r2 = dot(cc*vec2(1.0,0.86),cc*vec2(1.0,0.86));
	vec3 f = texture(TEXTURE,UV+cc*0.050*r2*crt).rgb; float l = dot(f,vec3(0.3,0.55,0.15));
	float e = rv*1.5-(1.0-smoothstep(0.0,0.7,l))*0.5;
	f = pow(max(f,0.0),vec3(1.10));
	f *= 1.0-0.40*smoothstep(0.35,1.05,length(cc*vec2(1.15,1.0)*1.25));
	vec2 gp = floor(SCREEN_UV*vec2(asp,1.0)*820.0); float tt = floor(TIME*24.0)*0.137; float gn = h(gp+fract(tt)*61.0)*0.6+h(floor(gp*0.5)+fract(tt*1.7)*37.0)*0.4-0.5;
	f += gn*0.034*(0.35+1.5*sqrt(clamp(l,0.0,1.0))*(1.0-0.55*l));      // grain, and no steps in the fog
	vec2 q = (abs(cc)-0.5)*vec2(asp,1.0)+0.045; float sd = length(max(q,0.0))+min(max(q.x,q.y),0.0)-0.045; f *= mix(1.0,smoothstep(0.004,-0.012,sd),crt);
	COLOR = vec4(max(f,0.0),smoothstep(0.0,1.0,clamp(e,0.0,1.0)))*vc;
}
