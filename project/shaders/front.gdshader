shader_type canvas_item;
render_mode unshaded;
// the film behind the title. It is flat, so it is given depth: what is low in the picture is near, and moves more when the phone is tilted
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 tilt = vec2(0.0);
uniform float push = 0.0;      // the way into the game: the lens goes into the picture
uniform float show = 0.0;      // it comes out of the dark, its lights first
uniform float asp = 1.777;
uniform vec4 crop = vec4(0.0,0.0,1.0,1.0); // the part of the film that fills this screen: offset, size
uniform float horizon = 0.60;
void fragment(){
	vec2 cc = UV-0.5; float n = texture(noise_tex,UV*vec2(asp,1.0)*0.35+vec2(TIME*0.010,0.0)).r;
	float near = smoothstep(horizon-0.18,1.0,UV.y);
	vec2 uv = 0.5+cc*(1.0-0.030-0.16*push*(0.6+0.8*near));
	uv.x -= tilt.x*(0.0030+0.0165*near); uv.y -= tilt.y*(0.0020+0.0060*near);
	uv += (vec2(n,texture(noise_tex,UV*vec2(asp,1.0)*0.9-vec2(0.0,TIME*0.02)).g)-0.5)*0.0016*near;   // the air is never quite still
	uv = clamp(uv,0.001,0.999)*crop.zw+crop.xy;
	vec3 c = texture(TEXTURE,uv).rgb;
	float l = dot(c,vec3(0.3,0.55,0.15)); float e = smoothstep(0.0,1.0,clamp(show*1.6-(1.0-smoothstep(0.0,0.6,l))*0.6,0.0,1.0));
	c = pow(max(c,0.0),vec3(1.16))*0.94;      // the lens lifts the middle again
	c += (fract(sin(dot(FRAGCOORD.xy+fract(TIME)*61.0,vec2(12.9898,78.233)))*43758.5453)-0.5)/140.0;
	COLOR = vec4(max(c,0.0)*e,1.0);
}
