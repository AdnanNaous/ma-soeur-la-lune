shader_type canvas_item;
render_mode unshaded;
// a face that is only darkness and two lights. The hair hangs in the wind of the scene, the rim is smoke, the body sinks into the
// night below, and because there is no mouth the eyes carry the voice
global uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D next_tex : source_color, filter_linear_mipmap;
uniform float mixv = 0.0;
uniform sampler2D hair : filter_linear_mipmap, hint_default_black;
uniform float has_hair = 0.0;
uniform float gust = 0.0;
uniform float talk = 0.0;      // 1 while words are coming
uniform float syl = 0.0;       // jumps with every syllable
uniform float seed = 0.0;
uniform float sink = 0.90;     // where the body is gone (0..1 from the top)
uniform vec2 look = vec2(0.0); // the head turns a little toward what it is thinking of
#define face(U) mix(texture(TEXTURE,U),texture(next_tex,U),mixv)
void fragment(){
	vec2 uv = UV; uv += look*0.010*smoothstep(0.75,0.15,uv.y); float below = smoothstep(0.10,0.62,uv.y);
	// each lock swings with its own phase, tips further than roots
	float ph = floor(uv.x*30.0)*0.7+seed; float sw = (sin(TIME*1.5+uv.y*5.0+ph*0.35)*0.0052 + sin(TIME*3.4+uv.y*11.0+ph)*0.0018 + gust*0.032*(0.75+0.25*sin(TIME*5.0+ph)))*below*has_hair;
	vec2 q = uv+vec2(sw, abs(sw)*0.25); float m = max(texture(hair,q).r, texture(hair,uv).r)*has_hair;
	vec2 fu = mix(uv,q,smoothstep(0.02,0.35,m));
	// the dark at the rim is smoke, and it never holds still
	float n1 = texture(noise_tex,uv*vec2(1.3,1.0)+vec2(seed*0.17,TIME*0.030)).r; float n2 = texture(noise_tex,uv*vec2(2.6,2.0)-vec2(TIME*0.018,-TIME*0.052)).g;
	vec4 a0 = texture(TEXTURE,fu); float rim = smoothstep(0.98,0.55,a0.a);
	fu += (vec2(n1,n2)-0.5)*0.055*rim;
	vec4 c = face(fu);
	c.a *= mix(1.0,smoothstep(0.18,0.62,n1*0.55+n2*0.45+c.a*0.55),rim);
	// eyes: what is bright in the middle of black. Their light spreads a little into the dark of the face
	vec4 wd = textureLod(TEXTURE,uv,5.0); float hol = smoothstep(0.34,0.10,dot(wd.rgb,vec3(0.34)))*smoothstep(0.80,0.97,wd.a)*(1.0-smoothstep(0.02,0.25,m)); // black all around, and solid
	vec3 halo = vec3(0.0); for (int i=0;i<10;i++){ float an = float(i)*2.4; float r = 0.008+0.0052*float(i); vec3 s = textureLod(TEXTURE,uv+vec2(cos(an),sin(an)*0.82)*r,2.5).rgb; float b = max(s.r,max(s.g,s.b)); halo += s*smoothstep(0.52,0.85,b); }
	float mx = max(c.r,max(c.g,c.b)); float e = smoothstep(0.45,0.80,mx)*hol;
	float v = 0.10*sin(TIME*1.3+seed)+talk*(0.10+0.42*syl);
	c.rgb += c.rgb*e*v; c.rgb += halo*0.1*hol*(0.55+0.9*talk*(0.35+0.65*syl)+0.12*sin(TIME*1.3+seed));
	// the body goes down into the night, unevenly, like something that stands in fog
	float d = uv.y+(n1-0.5)*0.10+(n2-0.5)*0.05; float gone = smoothstep(sink+0.02,sink-0.26,d);
	c.rgb *= mix(0.45,1.0,smoothstep(sink,sink-0.42,d)); c.a *= gone;
	COLOR = c*COLOR;
}
