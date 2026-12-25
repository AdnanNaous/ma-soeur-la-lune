shader_type canvas_item;
render_mode unshaded, blend_add;
uniform float power = 1.0;
uniform float flick = 0.15;
uniform float seed = 0.0;
void fragment(){
	vec4 c = texture(TEXTURE, UV);
	float f = 1.0 - flick*(0.5+0.5*sin(TIME*9.0+seed*7.0)*sin(TIME*5.3+seed*3.0)) - flick*0.6*(0.5+0.5*sin(TIME*23.0+seed));
	COLOR = vec4(c.rgb*COLOR.rgb*power*f, c.a*COLOR.a);
}
