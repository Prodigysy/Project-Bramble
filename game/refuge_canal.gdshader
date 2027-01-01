shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D shore_depth : filter_linear, repeat_disable;
uniform vec2 shore_origin;
uniform vec2 shore_size;
uniform float shore_range;
uniform vec4 far_bank[4];
uniform vec4 shore_boulders[4];
uniform bool passing;
uniform vec3 flotilla[5];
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

float bank_distance(vec2 p, vec4 segment) {
	vec2 direction = segment.zw - segment.xy;
	float t = clamp(dot(p - segment.xy, direction) / max(dot(direction, direction), 0.0001), 0.0, 1.0);
	return length(p - mix(segment.xy, segment.zw, t));
}

vec2 wave_slope(vec2 p, vec2 direction, float frequency, float speed, float strength) {
	float phase = dot(p, direction) * frequency + TIME * speed;
	return direction * cos(phase) * strength;
}

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = world_xz;
	vec2 flow = p + vec2(TIME * 0.61, TIME * 0.17);
	float depth = texture(shore_depth, (p - shore_origin) / shore_size).r * shore_range;
	for (int edge = 0; edge < 4; edge++) {
		depth = min(depth, bank_distance(p, far_bank[edge]));
		vec4 rock = shore_boulders[edge];
		float outline = (length((p - rock.xy) / max(rock.zw, vec2(0.01))) - 1.0) * min(rock.z, rock.w);
		depth = min(depth, max(0.0, outline));
	}
	float shallows = 1.0 - smoothstep(0.3, 3.2, depth);
	float bank_shadow = smoothstep(0.01, 1.22, depth);
	float broad = noise_at(p * vec2(0.33, 0.64));
	float swell = noise_at(flow * vec2(1.10, 2.63));
	float crosswind = noise_at(flow * vec2(5.1, 10.1) + vec2(0.0, swell * 1.40));
	vec2 warped = flow + vec2(swell * 0.31, broad * 0.51);
	vec2 slope = wave_slope(warped, vec2(0.39, 0.92), 16.8, 2.9, 0.16)
		+ wave_slope(warped, vec2(-0.49, 0.87), 12.1, -2.0, 0.15)
		+ wave_slope(warped, vec2(0.76, 0.65), 23.2, 4.8, 0.08);
	vec3 normal = normalize(vec3(slope.x, 1.0, slope.y));
	vec3 view = normalize(INV_VIEW_MATRIX[3].xyz - vec3(p.x, -1.60, p.y));
	vec3 half_vector = normalize(view + normalize(vec3(-0.13, 0.73, -0.61)));
	float reflection = pow(clamp(dot(normal, half_vector), 0.0, 1.0), 72.0);
	float fresnel = pow(1.0 - clamp(dot(view, normal), 0.0, 1.0), 2.5);
	vec3 color = mix(vec3(0.043, 0.095, 0.119), vec3(0.079, 0.169, 0.175), shallows);
	color *= (0.77 + broad * 0.25 + swell * 0.16) * (0.58 + bank_shadow * 0.42);
	color += vec3(0.056, 0.129, 0.152) * fresnel * (0.38 + crosswind * 0.68);
	float moon_path = 0.17 + 0.83 * lantern(p, vec2(11.04, -1.65), vec2(3.1, 13.0));
	float shimmer = smoothstep(0.44, 0.83, crosswind) * reflection;
	color += vec3(0.48, 0.73, 0.80) * shimmer * moon_path * 0.76;
	color += vec3(0.037, 0.094, 0.106) * moon_path * bank_shadow * (0.49 + swell * 0.63);
	float wash = 1.0 - smoothstep(0.027, 0.084, abs(depth - 0.32 - 0.09 * sin(p.x * 3.12 + p.y * 1.51 - TIME * 1.83)));
	color += vec3(0.29, 0.46, 0.48) * wash * smoothstep(0.48, 0.84, crosswind) * 0.43;

	vec2 slip = vec2(slope.x * 1.36, slope.y * 0.65);
	float warm = max(lantern(p + slip, vec2(11.5, 18.8), vec2(1.77, 3.69)),
		max(lantern(p + slip, vec2(26.9, 16.95), vec2(1.53, 3.98)), lantern(p + slip, vec2(5.8, 19.8), vec2(1.28, 2.75))));
	warm = max(warm, max(lantern(p + slip, vec2(12.8, 2.67), vec2(0.79, 3.64)), lantern(p + slip, vec2(17.4, 2.67), vec2(0.79, 3.64))));
	if (p.y < 0.0) {
		for (int i = 0; i < 3; i++) {
			vec2 lamp = mix(far_bank[i].xy, far_bank[i].zw, 0.25);
			warm = max(warm, lantern(p + slip, lamp + vec2(0.0, 1.28), vec2(0.86, 3.14)));
		}
	}
	if (passing && p.y < 1.0 && abs(p.x - flotilla[2].x) < 4.0) {
		for (int i = 0; i < 5; i++) {
			vec2 lamp = flotilla[i].xy;
			float size = flotilla[i].z;
			float glow = lantern(p + slip * 0.45, lamp, vec2(1.0, 0.83) * size);
			float trail = lantern(p + slip, lamp + vec2(0.0, size * 0.61), vec2(0.44, 1.43) * size);
			color += vec3(0.47, 0.21, 0.036) * (glow * 0.78 + trail * crosswind);
			warm = max(warm, trail);
		}
	}
	color += vec3(0.15, 0.067, 0.012) * warm * (0.4 + crosswind);
	color += vec3(0.87, 0.53, 0.19) * warm * smoothstep(0.42, 0.94, reflection) * (0.19 + crosswind * 0.60);

	vec2 drift = (p + vec2(TIME * 0.047, sin(TIME * 0.47) * 0.052)) * vec2(4.75, 5.3);
	vec2 seed = floor(drift);
	vec2 leaf_center = vec2(grain(seed), grain(seed + vec2(3.2, 1.5))) * 0.40 + 0.30;
	vec2 leaf = fract(drift) - leaf_center;
	float turn = grain(seed + 6.43) * 6.283 + sin(TIME * 0.45) * 0.18;
	leaf = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * leaf;
	float raft = max(lantern(p, vec2(10.2, -3.2), vec2(2.7, 1.13)),
		max(lantern(p, vec2(16.32, 19.71), vec2(2.47, 1.53)), lantern(p, vec2(29.35, 18.73), vec2(2.15, 1.56))));
	float scatter = max(raft, smoothstep(0.64, 0.79, noise_at(p * vec2(0.57, 0.49))) * shallows);
	float outline = length(vec2(leaf.x, leaf.y * 1.65)) + abs(leaf.x) * 0.13;
	float fleck = (1.0 - smoothstep(0.17, 0.21, outline)) * step(0.61, grain(seed + 13.04));
	vec3 autumn = mix(vec3(0.38, 0.20, 0.095), vec3(0.72, 0.46, 0.20), grain(seed + 23.8));
	color = mix(color, autumn, fleck * scatter * 0.88);
	ALBEDO = color;
}
