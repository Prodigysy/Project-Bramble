shader_type spatial;
render_mode cull_disabled;

float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.103, 0.119, 0.097));
	v += dot(v, v.yzx + 31.71);
	return fract((v.x + v.y) * v.z);
}

float tarnish(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1,0)), f.x), mix(hash(i + vec2(0,1)), hash(i + vec2(1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * vec2(4.0, 1.0);
	float speck = tarnish(p * 116.0);
	float age = tarnish(p * vec2(12,5)) * 0.51 + tarnish(p * 29.0) * 0.31 + speck * 0.18;
	float y = UV.y;
	float x = abs(fract(UV.x * 12.0) - 0.5);
	float arch = abs(y - 1.14 + 0.48 * x + 1.56 * x * x);
	float diamond = abs(abs(y - 0.77) + x * 0.95 - 0.137);
	float relief = min(arch, min(diamond, abs(x - 0.477) + max(0.0,y-0.64)));
	float gold = 1.0 - smoothstep(0.009, 0.032, relief + max(0.0, 0.47-y));
	float bands = min(min(abs(y-1.397), abs(y-1.236)), min(abs(y-0.40),abs(y-0.082)));
	gold = max(gold, 1.0 - smoothstep(0.015, 0.034, bands));
	gold = max(gold, 1.0 - smoothstep(0.015, 0.034, abs(y - 0.277) + abs(fract(UV.x*48.0)-0.5)*0.073));
	vec3 base = mix(vec3(0.40,0.265,0.145),vec3(0.145,0.30,0.259),smoothstep(0.42,0.65,age));
	base = mix(base,vec3(0.79,0.55,0.258),gold * (1.0 - smoothstep(0.56,0.84,age)));
	ALBEDO = base * (0.66 + 0.50 * speck) * mix(0.36,1.0,COLOR.r);
	METALLIC = 0.18 + gold * 0.16;
	ROUGHNESS = 0.63 - gold * 0.28 + speck * 0.09;
}
