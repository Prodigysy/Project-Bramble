shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float age = 0.0;
uniform float remaining = 1.0;
uniform float half_span = 0.0;
uniform float seed_value = 0.0;

float hash21(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 point) {
	vec2 tile = floor(point);
	vec2 uv = fract(point);
	uv = uv * uv * (3.0 - 2.0 * uv);
	return mix(
		mix(hash21(tile), hash21(tile + vec2(1.0, 0.0)), uv.x),
		mix(hash21(tile + vec2(0.0, 1.0)), hash21(tile + vec2(1.0)), uv.x),
		uv.y
	);
}

void fragment() {
	vec2 local = (UV * 2.0 - 1.0) * vec2(1.12, 1.12 + half_span);
	vec2 rim_point = vec2(local.x, local.y - clamp(local.y, -half_span, half_span));
	vec2 sample_point = local + vec2(seed_value, seed_value * 0.71);
	float dist = length(rim_point);
	float spread = mix(0.38, 1.0, smoothstep(0.0, 0.18, age));
	float swell = (noise2(normalize(rim_point + vec2(0.00001)) * 3.2 + seed_value) - 0.5) * 0.12;
	float edge = dist - spread + swell;
	float coverage = 1.0 - smoothstep(-0.027, 0.022, edge);
	float wet_rim = smoothstep(-0.14, -0.035, edge) * coverage;

	float flow = noise2(sample_point * 3.1 + vec2(age * 0.47, -age * 0.34));
	float streaks = noise2(sample_point * vec2(8.0, 3.5) + vec2(-age * 0.45, flow));
	float sheen = smoothstep(0.54, 0.91, flow * 0.57 + streaks * 0.43);
	float crest = 1.0 - smoothstep(0.015, 0.065, abs(dist - mix(0.08, 0.98, smoothstep(0.0, 0.27, age))));
	crest *= 1.0 - smoothstep(0.10, 0.33, age);

	vec2 bubble_grid = sample_point * 4.2;
	vec2 tile = floor(bubble_grid);
	float random = hash21(tile);
	float cycle = fract(age * (0.66 + random * 0.62) + random * 7.3);
	vec2 center = 0.28 + 0.44 * vec2(random, hash21(tile + vec2(4.0, 7.0)));
	float bubble_size = mix(0.05, 0.18, smoothstep(0.0, 0.70, cycle));
	float bubble_dist = length(fract(bubble_grid) - center);
	float bubble_rim = 1.0 - smoothstep(0.012, 0.038, abs(bubble_dist - bubble_size));
	bubble_rim *= smoothstep(0.04, 0.26, cycle) * (1.0 - smoothstep(0.69, 0.96, cycle));
	bubble_rim *= step(0.51, random) * (1.0 - smoothstep(-0.18, 0.0, edge));

	vec3 acid = mix(vec3(0.035, 0.13, 0.105), vec3(0.12, 0.39, 0.25), flow);
	acid += vec3(0.16, 0.36, 0.24) * sheen;
	acid += vec3(0.17, 0.43, 0.29) * wet_rim * (0.36 + streaks * 0.64);
	acid += vec3(0.31, 0.57, 0.35) * (bubble_rim * 0.76 + crest * 0.32);
	ALBEDO = acid;
	ALPHA = coverage * smoothstep(0.0, 0.34, remaining) * (0.61 + wet_rim * 0.15 + sheen * 0.10);
}
