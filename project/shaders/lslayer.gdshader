shader_type canvas_item;
render_mode unshaded;
// one layer of a loading scene: trees lean in the wind, water never lies still
global uniform float wind;
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float sway = 0.0;
uniform float wet = 0.0;     // where the water begins, 0..1 from the top; 0: no water
void fragment(){
	vec2 uv = UV; float h = clamp(0.9-uv.y,0.0,1.0);
	uv.x += sway*h*h*(0.0042*sin(TIME*0.9+uv.x*7.0)+wind*0.006)+sway*h*0.0010*sin(TIME*2.7+uv.x*41.0+uv.y*17.0);
	if (wet > 0.0) { float d = smoothstep(wet,wet+0.03,uv.y); float z = (uv.y-wet)*6.0; uv.x += d*(0.0018+0.0050*z)*0.6*sin(uv.y*260.0/(1.0+z*2.0)-TIME*1.6+3.0*texture(noise_tex,uv*vec2(3.0,1.0)).r); }
	COLOR = texture(TEXTURE,uv)*COLOR;
}
