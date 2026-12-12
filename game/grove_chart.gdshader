shader_type canvas_item;
render_mode unshaded;

uniform vec2 dimensions;
uniform vec2 channel;
uniform bool compact;

float noise_at(vec2 p) {
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	vec2 base = floor(p);
	vec4 n = fract(sin(dot(base, vec2(17.31, 56.43)) + vec4(0.0,17.31,56.43,73.74)) * 3217.17);
	return mix(mix(n.x,n.y,f.x),mix(n.z,n.w,f.x),f.y);
}

void fragment() {
	vec2 p = UV * dimensions;
	float speck = noise_at(p * 0.036);
	float wash = noise_at(p * 0.0075) + 0.25 * speck;
	vec2 edge = min(p, dimensions - p);
	float coast = min(edge.x,edge.y) + (wash - 0.7) * 81.0;
	float bank = abs(p.x - channel.x) - channel.y + 9.0 * (wash - 0.62);
	float river = 1.0 - smoothstep(-3.0, 3.0, bank);
	float line = 1.0 - smoothstep(0.0, compact ? 15.0 : 6.0, abs(bank));
	float road = texture(TEXTURE, UV).r;
	float shoulder = smoothstep(0.04, 0.47, road);
	float trail = smoothstep(0.38, 0.96, road);
	float etching = smoothstep(0.24,0.42,road) * (1.0 - smoothstep(0.7,0.99,road));
	vec3 forest = mix(vec3(0.095, 0.138, 0.15), vec3(0.31, 0.36, 0.29), wash);
	forest += 0.055 * smoothstep(0.83, 1.0, sin(p.y * 0.069 + 9.0 * wash));
	vec3 water = vec3(0.19, 0.43, 0.49) + 0.055 * sin(p.x * 0.24 + 6.0 * wash);
	vec3 ink = mix(forest, water, river);
	ink = mix(ink, vec3(0.80, 0.76, 0.58), line);
	ink = mix(ink, vec3(0.24,0.19,0.14), shoulder * (1.0-river));
	ink = mix(ink, vec3(0.95,0.81,0.56) * (0.85 + 0.22 * speck), trail * (1.0-river));
	if (compact) {
		vec2 d = abs(UV - 0.5) * vec2(192.0, 108.0) - vec2(89.0,47.0);
		float frame = length(max(d,vec2(0.0))) + min(max(d.x,d.y),0.0) - 7.0;
		COLOR = vec4(mix(ink, vec3(0.69,0.54,0.35), smoothstep(-2.2,-0.6,frame)),1.0-smoothstep(-1.0,0.0,frame));
	} else {
		float rim = 1.0 - smoothstep(0.0, 11.0, abs(coast - 47.0));
		ink = mix(ink, vec3(0.87,0.75,0.56),rim * 0.25);
		float alpha = 0.22 + 0.13 * river + line * 0.38 + shoulder * 0.13 + etching * 0.39;
		ink = mix(ink, vec3(0.96,0.82,0.59), etching);
		alpha *= smoothstep(0.0, 140.0, coast);
		COLOR = vec4(ink,alpha * smoothstep(0.0, 59.0,coast));
	}
}
