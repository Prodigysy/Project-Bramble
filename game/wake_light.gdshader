shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

uniform float clock;
uniform float gain = 1.0;
uniform int effect = 0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	vec2 p = UV*2.0-1.0;
	float phase = world.x*3.1+world.z*2.17;
	float shimmer = 0.94+0.037*sin(5.3*clock+phase)+0.029*cos(8.13*clock+phase);
	float opacity = 0.0;
	if (effect == 0) {
		float r = max(0.0,1.0-length(p));
		opacity = r*r*(0.62+1.91*r*r*r*r*r)*shimmer;
	} else if (effect == 1) {
		float mist = texture(noise_tex,world.xz*0.126+vec2(clock*0.05,clock*0.013)+world.y*0.051).r;
		float beams = texture(noise_tex,vec2(p.x*0.54+clock*0.007,clock*0.009)).r;
		opacity = (1.0-smoothstep(0.16,1.0,abs(p.x)))*(1.0-smoothstep(0.32,1.0,abs(p.y)))*mist*(0.29+1.43*beams);
	} else if (effect == 2) {
		float n = texture(noise_tex,vec2(UV.x*0.37,UV.y*0.52-clock*0.19)).r;
		opacity = (1.0-smoothstep(0.21,1.0,abs(p.x)))*(1.0-UV.y*0.96)*(0.58+n*0.81);
	} else {
		float n = texture(noise_tex,vec2(UV.x*0.64,UV.y*0.91-clock*0.21)).r;
		opacity = (1.0-smoothstep(0.2,0.93,abs(p.x)))*(1.0-smoothstep(0.53,0.99,abs(p.y)))*(0.24+n);
	}
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	ALPHA = clamp(COLOR.a*gain*opacity,0.0,1.0);
}
