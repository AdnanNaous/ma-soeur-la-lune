shader_type canvas_item;
render_mode unshaded;
// moon shadow of a sprite, laid on the ground and softening with distance from the feet
uniform float k = 0.0;
uniform float hgt = 200.0;
varying float d;
void vertex(){ d = clamp(-VERTEX.y/hgt,0.0,1.0); }
void fragment(){ float b = 1.5+3.5*d; float a = textureLod(TEXTURE,UV,b).a; COLOR = vec4(0.012,0.004,0.012,smoothstep(0.05,0.95,a)*k*(1.0-0.65*d)); }
