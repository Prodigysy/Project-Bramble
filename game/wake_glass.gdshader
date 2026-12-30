shader_type spatial;
render_mode cull_disabled, unshaded;

uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform float temper = 0.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	vec2 at = UV*vec2(0.39,0.31) + vec2(0.0,-clock*0.422);
	float n = texture(noise_tex,at).x;
	float fine = texture(noise_tex,at*vec2(1.43,0.76)+n*0.52).r;
	float dots = texture(noise_tex,world.xz*1.1 + world.y*0.18 + clock*0.11).r;
	float flux = smoothstep(0.26,0.79,n*0.45+fine*0.48+dots*0.142) + 0.11*sin(at.y*46.0+n*4.86);
	float edge = smoothstep(0.001,0.19,min(UV.x,1.0-UV.x));
	vec3 lava = mix(vec3(0.89,0.153,0.024),vec3(1.35,1.07,0.295),flux);
	vec3 gem = mix(vec3(0.03,0.145,0.136),vec3(0.24,0.82,0.62),flux);
	vec3 tone = mix(lava,gem,temper)*(0.58+0.52*edge);
	ALBEDO = OUTPUT_IS_SRGB ? tone : pow(max(tone,vec3(0.0)),vec3(2.2));
}
