shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled, depth_draw_never;
#ifndef LQ
#define LQ 3
#endif
// black water in a 3D room (Set3.pool). It shows the room behind it upside down: the ray from the eye is thrown back at the surface and followed to the wall behind the water.
// From Medium on the depth of the picture tells what stands in between, so a pillar meets its own reflection where it goes under
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D scr : hint_screen_texture, repeat_disable, filter_linear;
#if LQ >= 2
uniform sampler2D dtx : hint_depth_texture, repeat_disable, filter_nearest;
#endif
uniform float back = -8.0;
uniform float stir = 1.0;     // how restless it is
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
vec3 at(mat4 pv, vec3 p) { vec4 q = pv*vec4(p,1.0); return vec3(q.xy/q.w*0.5+0.5,q.w); }
void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD; vec3 v = normalize(wp-eye);
	vec2 a = texture(noise_tex,wp.xz*vec2(0.055,0.19)+TIME*vec2(0.006,0.011)).rg-0.5, b = texture(noise_tex,wp.zx*vec2(0.42,0.13)-TIME*vec2(0.014,0.008)).rg-0.5;
	vec2 n = (a*0.7+b*0.5)*0.085*stir;
	vec3 r = reflect(v,normalize(vec3(n.x*0.6,1.0,n.y)));
	mat4 pv = PROJECTION_MATRIX*VIEW_MATRIX;
	float w = back; vec3 q; vec3 h;
	for (int i = 0; i < (LQ >= 2 ? 3 : 1); i++) {
		h = wp+r*((w-wp.z)/min(r.z,-0.02)); q = at(pv,h);
#if LQ >= 2
		vec2 s = clamp(q.xy,vec2(0.002),vec2(0.998)); vec4 e = INV_PROJECTION_MATRIX*vec4(s*2.0-1.0,textureLod(dtx,s,0.0).r*2.0-1.0,1.0);
		float z = (INV_VIEW_MATRIX*vec4(e.xyz/e.w,1.0)).z; w = clamp(z,back-3.4,wp.z-0.02);
#endif
	}
	vec2 s = clamp(q.xy,vec2(0.002),vec2(0.998)); float out_ = smoothstep(0.86,1.04,q.y)+smoothstep(0.0,-0.10,q.x)+smoothstep(1.0,1.10,q.x);
	vec3 c = textureLod(scr,s,0.0).rgb*(1.0-clamp(out_,0.0,1.0)*0.75);
	float f = 0.10+0.90*pow(1.0-clamp(-v.y,0.0,1.0),3.2);
	float gl = smoothstep(0.62,0.80,texture(noise_tex,wp.xz*vec2(0.9,3.4)+TIME*vec2(0.02,-0.03)).r);
	ALBEDO = vec3(0.004,0.006,0.010)+c*f*(1.05+gl*0.5);
	ALPHA = 1.0;
}
