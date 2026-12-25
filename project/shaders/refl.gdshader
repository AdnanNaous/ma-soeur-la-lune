shader_type canvas_item;
render_mode unshaded;
// planar reflection of a figure in ice and wet stone: rippled, fading with depth
global uniform vec4 amb : source_color;
global uniform vec4 moon : source_color;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float k = 0.3;
uniform float hgt = 200.0;
varying float d; varying vec2 wp;
void vertex(){ d = clamp(-VERTEX.y/hgt,0.0,1.0); wp = (MODEL_MATRIX*vec4(VERTEX,0.0,1.0)).xy; }
void fragment(){
	float n = texture(noise_tex, wp*vec2(0.004,0.03)+vec2(TIME*0.02,TIME*0.03)).r-0.5; vec2 uv = UV+vec2(n*TEXTURE_PIXEL_SIZE.x*26.0*(0.25+d),0.0);
	vec4 c = textureLod(TEXTURE,uv,1.0+2.0*d); COLOR = vec4(c.rgb*(amb.rgb*1.6+moon.rgb*0.45), c.a*k*(1.0-d)*(0.65+0.9*(n+0.5)));
}
