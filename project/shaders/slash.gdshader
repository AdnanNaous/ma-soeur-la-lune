shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// one stroke of the lantern, painted like a brush full of light. UV.x: 0 where the stroke began, 1 at the flame. UV.y: 0 outside, 1 inside
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 col : source_color = vec4(1.0,0.72,0.40,1.0);
uniform vec4 core : source_color = vec4(1.0,0.97,0.92,1.0);
uniform float age = 0.0;
uniform float seed = 0.0;
uniform float heat = 0.0;
void fragment(){
	float u = UV.x; float v = UV.y;
	float br = texture(noise_tex, vec2(u*0.55+seed, v*0.95+seed*1.7)).r;            // bristles, long in the direction of the stroke
	float fi = texture(noise_tex, vec2(u*2.6-TIME*0.6+seed, v*3.0)).g;
	float w = pow(max(u,0.0),0.75);                                                // thin tail, full belly
	float e = v/max(w,0.02);                                                       // 0 at the edge, 1 where the stroke ends inside
	float body = smoothstep(1.0,0.55,e+(br-0.5)*0.9);
	float worn = smoothstep(age*1.25-0.10, age*1.25+0.22, br*0.55+u*0.55);         // it breaks up from the tail, along the bristles
	body *= worn;
	float edge = smoothstep(0.17,0.03,e)*smoothstep(0.0,0.012,v+0.004)*worn*smoothstep(0.02,0.35,u);
	float inkb = body*smoothstep(0.25,0.80,e)*0.62;                                 // the inside of the stroke is ink
	vec3 c = col.rgb*body*(0.55+0.75*fi)*smoothstep(1.0,0.10,e)*1.05 + core.rgb*edge*1.5;
	c += vec3(1.0,0.42,0.12)*heat*body*smoothstep(0.55,0.85,fi)*1.4;
	float fade = 1.0-smoothstep(0.55,1.0,age);
	float a = clamp(inkb+edge*0.5,0.0,0.85)*fade;
	COLOR = vec4(c*fade + vec3(0.012,0.014,0.030)*a, a)*COLOR.a;
	COLOR.a = a*COLOR.a;
}
