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

#include "res://game/skill_floor.gdshaderinc"

void vertex() {
	vec2 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y += surface_lift(world);
}

void fragment() {
	vec2 local = (UV * 2.0 - 1.0) * vec2(1.12, 1.12 + half_span);
	vec2 rim_point = vec2(local.x, local.y - clamp(local.y, -half_span, half_span));
	vec2 sample_point = local + vec2(seed_value, seed_value * 0.71);
	float dist = length(rim_point);
	float spread = mix(0.38, 1.0, smoothstep(0.0, 0.18, age));
	float grit = noise2(sample_point * 18.7);
	float swell = (noise2(sample_point * 4.1) - 0.5) * 0.14 + (grit - 0.5) * 0.051;
	float edge = dist - spread + swell;
	float aa = max(0.008, fwidth(dist));
	float coverage = 1.0 - smoothstep(-0.019 - aa, 0.012 + aa, edge);
	float wet_rim = smoothstep(-0.13, -0.021, edge) * coverage;

	float flow = noise2(sample_point * 3.1 + vec2(age * 0.47, -age * 0.34));
	float streaks = noise2(sample_point * vec2(8.0, 3.5) + vec2(-age * 0.45, flow));
	float density = flow * 0.52 + streaks * 0.34 + grit * 0.14;
	float sheen = smoothstep(0.51, 0.79, density);
	float film = 1.0 - smoothstep(0.0, 0.04, abs(density - 0.60));
	float crest = 1.0 - smoothstep(0.015, 0.065, abs(dist + swell - mix(0.08, 0.98, smoothstep(0.0, 0.27, age))));
	crest *= 1.0 - smoothstep(0.10, 0.33, age);

	vec2 bubble_grid = sample_point * 4.2;
	vec2 tile = floor(bubble_grid);
	float random = hash21(tile);
	float cycle = fract(age * (0.66 + random * 0.62) + random * 7.3);
	vec2 center = 0.28 + 0.44 * vec2(random, hash21(tile + vec2(4.0, 7.0)));
	float bubble_size = mix(0.05, 0.18, smoothstep(0.0, 0.70, cycle));
	vec2 direction = fract(bubble_grid) - center;
	float bubble_dist = length(direction);
	float bubble_rim = 1.0 - smoothstep(0.012, 0.038, abs(bubble_dist - bubble_size));
	bubble_rim *= smoothstep(0.04, 0.26, cycle) * (1.0 - smoothstep(0.69, 0.96, cycle));
	bubble_rim *= step(0.51, random) * (1.0 - smoothstep(-0.18, 0.0, edge));

	float froth = smoothstep(0.40, 0.79, grit * 0.54 + streaks * 0.46);
	float glint = smoothstep(-0.05, 0.10, -direction.x - direction.y);
	vec3 acid = mix(vec3(0.047, 0.069, 0.035), vec3(0.30, 0.34, 0.13), density);
	acid += vec3(0.29, 0.28, 0.10) * sheen + vec3(0.12, 0.13, 0.10) * film * streaks;
	acid += vec3(0.50, 0.49, 0.22) * wet_rim * (0.29 + froth * 0.71);
	acid += vec3(0.71, 0.67, 0.39) * (bubble_rim * (0.22 + 0.61 * glint) + crest * 0.30);
	ALBEDO = acid;
	ALPHA = coverage * smoothstep(0.0, 0.34, remaining) * (0.65 + wet_rim * 0.21 + sheen * 0.09);
}
