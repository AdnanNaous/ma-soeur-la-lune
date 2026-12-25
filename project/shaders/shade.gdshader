shader_type canvas_item;
render_mode unshaded;
// shadow a thing throws on the wall behind it: its own shape, softer the further it is thrown
uniform float k = 0.5;
uniform float soft = 2.5;
void fragment(){ vec2 p = TEXTURE_PIXEL_SIZE*soft*2.2; float a = textureLod(TEXTURE,UV,soft).a*0.4+(textureLod(TEXTURE,UV+p,soft).a+textureLod(TEXTURE,UV-p,soft).a+textureLod(TEXTURE,UV+vec2(p.x,-p.y),soft).a+textureLod(TEXTURE,UV+vec2(-p.x,p.y),soft).a)*0.15; COLOR = vec4(0.004,0.004,0.012,smoothstep(0.04,0.96,a)*k*COLOR.a); }
