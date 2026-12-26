shader_type canvas_item;
render_mode unshaded, blend_disabled;
// the finished picture of a small phone, worked out on fewer lines, is only laid on the glass here
uniform sampler2D src : filter_linear, repeat_disable;
void fragment(){ COLOR = vec4(texture(src,UV).rgb,1.0); }
