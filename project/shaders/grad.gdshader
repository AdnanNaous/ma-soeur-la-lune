shader_type canvas_item;
render_mode unshaded;
// soft occlusion: dark where two surfaces meet
uniform vec4 col : source_color = vec4(0.0,0.0,0.01,0.8);
uniform vec2 dir = vec2(0.0,1.0);
void fragment(){ float u = dir.y > 0.5 ? UV.y : (dir.y < -0.5 ? 1.0-UV.y : (dir.x > 0.5 ? UV.x : 1.0-UV.x)); COLOR = vec4(col.rgb,col.a*pow(u,2.1)); }
