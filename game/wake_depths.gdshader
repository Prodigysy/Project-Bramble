shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D mirror : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform int region = 0;
uniform float clock;
uniform float reflected = 0.0;
uniform vec3 lamps[8];
varying vec2 world;

float seed(vec2 x) {
	vec3 v = fract(x.xyx * vec3(0.103, 0.113, 0.137));
	v += dot(v,v.yzx + 33.3);
	return fract((v.x+v.y)*v.z);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

void fragment() {
	vec2 xz = world;
	float s = clock;
	vec2 drift = vec2(0.035*s,-0.028*s);
	float n0 = texture(noise_tex,xz*0.042+drift*0.38).r;
	float n1 = texture(noise_tex,xz*vec2(0.141,0.462)-drift).r;
	float n2 = texture(noise_tex,xz*vec2(0.264,1.04)+drift*1.65+n1*0.12).r;
	float n3 = texture(noise_tex,xz*vec2(0.701,2.12)-drift*1.98+n2*0.16).r;
	vec2 ripples = vec2(n1+n3-1.0,n2+n3-1.0);
	vec3 base;
	if (region == 1) {
		float flow = texture(noise_tex,xz*0.058+vec2(s*0.011,-s*0.018)+ripples.x*0.064).r;
		float heat = smoothstep(0.42,0.82,n0*0.71+flow*0.29);
		float metal = texture(noise_tex,xz*0.19+flow*0.17+vec2(clock*0.013,0.0)).r;
		float cracks = 1.0-smoothstep(0.005,0.031,abs(metal-0.46));
		float ash = smoothstep(0.92,0.986,fract(xz.x*0.86))*smoothstep(0.84,0.975,fract(xz.y*0.86));
		base = mix(vec3(0.065,0.059,0.077),vec3(0.244,0.085,0.062),flow);
		base = mix(base,vec3(0.49,0.115,0.028),heat*0.98);
		base += (cracks*0.495+smoothstep(0.86,0.95,n3))*heat*vec3(0.74,0.235,0.083);
		base += vec3(0.91,0.413,0.093)*ash*metal*heat;
		base *= 0.96 + 0.124*(n1+n3-1.0);
	} else {
		float calm = region==0 ? 1.0 : 0.56;
		vec2 uv = vec2(SCREEN_UV.x,1.0-SCREEN_UV.y) + ripples*vec2(0.018,0.052)*calm;
		vec3 image = texture(mirror,clamp(uv,vec2(0.002),vec2(0.998))).rgb;
		vec3 deep = region==0 ? vec3(0.023,0.083,0.135) : vec3(0.054,0.066,0.147);
		vec3 sky = region==0 ? vec3(0.18,0.338,0.43) : vec3(0.22,0.30,0.553);
		float light = smoothstep(0.235,0.765,0.52*n0+0.31*n1+0.17*n2);
		base = mix(deep,sky,light*0.60+0.07);
		base += (n3-0.5)*sky*0.32;
		base = mix(base,base*0.47+image*vec3(0.51,0.59,0.73),reflected);
		float glint = smoothstep(0.65,0.8,n1*0.31+n2*0.36+n3*0.33);
		base += vec3(0.47,0.70,0.85)*glint*0.79;
		for (int i=0;i<8;i++) {
			vec2 delta = xz-lamps[i].xy;
			delta.x += ripples.y*0.54;
			float glow = 1.0-smoothstep(0.0,1.0,length(delta*vec2(1.22,0.31)));
			base += vec3(1.0,0.52,0.16)*lamps[i].z*glow*(0.13+0.84*smoothstep(0.42,0.77,n3+0.17*ripples.x));
		}
		vec2 st = xz*1.91 + vec2(n1,n0)*1.23;
		float rnd = seed(floor(st));
		float t = fract(clock*1.28+0.021+rnd*7.37);
		float d = abs(length(fract(st)-0.53+ripples.xy*0.042)-t*0.329);
		base += vec3(0.23,0.37,0.57)*(1.0-smoothstep(0.004,0.041,d))*(1.0-t)*step(0.917,rnd);
		float crest = sin(xz.y*29.0+n1*12.0+n3*1.94+s*2.7+sin(xz.x*3.1+n2*2.0));
		float light_band = pow(max(0.0,crest),10.0)*smoothstep(0.41,0.71,n2)*smoothstep(0.33,0.64,n1);
		base += (sky*0.39+vec3(0.135))*light_band;
		base *= vec3(0.82,0.9,0.98)*(0.91+0.12*n3);
	}
	ALBEDO = OUTPUT_IS_SRGB ? base : pow(max(base,vec3(0.0)),vec3(2.2));
}
