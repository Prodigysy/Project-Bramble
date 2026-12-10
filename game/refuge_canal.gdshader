shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D shore_depth : filter_linear, repeat_disable;
uniform vec2 shore_origin;
uniform vec2 shore_size;
uniform float shore_range;
varying vec2 world_xz;

float grain(vec2 p) {
	vec3 value = fract(vec3(p.xyx) * 0.1031);
	value += dot(value, value.yzx + 33.33);
	return fract((value.x + value.y) * value.z);
}

float noise_at(vec2 p) {
	vec2 tile = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(grain(tile), grain(tile + vec2(1, 0)), f.x),
		mix(grain(tile + vec2(0, 1)), grain(tile + vec2(1)), f.x), f.y);
}

float lantern(vec2 p, vec2 at, vec2 size) {
	vec2 offset = (p - at) / size;
	return 1.0 - smoothstep(0.0, 1.0, dot(offset, offset));
}

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = world_xz;
	vec2 flow = p + vec2(TIME * 0.81, TIME * 0.12);
	float depth = texture(shore_depth, (p - shore_origin) / shore_size).r * shore_range;
	float shallows = 1.0 - smoothstep(0.3, 3.2, depth);
	float bank_shadow = smoothstep(0.01, 1.22, depth);
	float broad = noise_at(p * vec2(0.33, 0.64));
	float swell = noise_at(flow * vec2(1.16, 2.45));
	float ripple = noise_at(flow * vec2(2.84, 11.6) + vec2(swell * 1.1, swell * 1.7));
	float wave = noise_at((p - vec2(TIME * 0.35, 0.0)) * vec2(0.69, 4.65));
	float broken_glints = smoothstep(0.70, 0.96, ripple) * smoothstep(0.30, 0.81, wave + swell * 0.14);
	vec3 color = mix(vec3(0.021, 0.067, 0.082), vec3(0.056, 0.139, 0.145), shallows);
	color *= 0.76 + broad * 0.23 + swell * 0.27;
	float moon_path = 0.19 + 0.81 * lantern(p, vec2(12.4, 2.0), vec2(4.5, 15.0));
	color += vec3(0.39, 0.64, 0.65) * broken_glints * moon_path * 0.64;
	float wash = 1.0 - smoothstep(0.035, 0.15, abs(depth - 0.46 - 0.11 * sin(p.x * 2.04 + p.y - TIME * 1.83)));
	color += vec3(0.16, 0.32, 0.31) * wash * smoothstep(0.40, 0.81, swell) * 0.66;
	float warm = max(lantern(p, vec2(11.9, 18.7), vec2(1.7, 3.0)),
		max(lantern(p, vec2(26.9, 16.9), vec2(1.5, 4.0)), lantern(p, vec2(6.7, 19.8), vec2(1.47, 2.85))));
	color *= 0.56 + bank_shadow * 0.44;
	color += vec3(0.48, 0.22, 0.076) * warm * smoothstep(0.37, 0.82, ripple) * wave * 0.64;
	vec2 drift = (p + vec2(TIME * 0.06, sin(TIME * 0.55) * 0.033)) * vec2(5.6, 8.3);
	vec2 seed = floor(drift);
	vec2 leaf_center = vec2(grain(seed), grain(seed + vec2(3.2, 1.5))) * 0.58 + 0.21;
	vec2 leaf = fract(drift) - leaf_center;
	float scatter = smoothstep(0.62, 0.9, noise_at(p * vec2(0.72, 0.57)));
	float fleck = (1.0 - smoothstep(0.06, 0.16, length(leaf * vec2(1.0, 1.6)))) * step(0.82, grain(seed + 13.04));
	color = mix(color, vec3(0.31, 0.18, 0.079), fleck * scatter * (0.30 + shallows * 0.50));
	ALBEDO = color;
}
