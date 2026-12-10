shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform bool striking = false;
uniform vec2 footprint = vec2(5.0625, 3.75);

void fragment() {
	vec2 ground = (UV - vec2(0.5, 0.0)) * footprint;
	vec2 margins = min(UV, 1.0 - UV) * footprint;
	float edge = 1.0 - smoothstep(0.035, 0.125, min(margins.x, margins.y));
	float angle = atan(ground.x, max(0.015, ground.y));
	float distance_from_boss = length(ground);
	if (striking) {
		float blade = mix(-1.30, 1.30, smoothstep(0.0, 1.0, sqrt(progress)));
		float along_blade = angle - blade;
		float streak = 1.0 - smoothstep(0.05, 0.48, abs(along_blade));
		float trail = smoothstep(-1.10, -0.10, along_blade) * (1.0 - smoothstep(0.05, 0.34, along_blade));
		float tips = 1.0 - smoothstep(0.065, 0.22, abs(distance_from_boss - 3.23));
		float width = smoothstep(0.37, 1.19, distance_from_boss) * (1.0 - smoothstep(3.35, 3.96, distance_from_boss));
		ALBEDO = mix(vec3(0.65, 0.23, 0.10), vec3(1.0, 0.87, 0.58), max(streak * 0.67, trail * tips));
		ALPHA = max(streak * width * 0.58, trail * width * (0.17 + 0.72 * tips)) * (1.0 - smoothstep(0.59, 1.0, progress));
	} else {
		float scan = 1.0 - smoothstep(0.025, 0.20, abs(UV.y - progress));
		float hatch = smoothstep(0.62, 0.79, fract((ground.x - ground.y) * 2.4 - progress * 0.75));
		float fill = 1.0 - smoothstep(progress - 0.12, progress + 0.04, UV.y);
		ALBEDO = mix(vec3(0.58, 0.16, 0.09), vec3(1.0, 0.58, 0.26), max(edge, scan * 0.75));
		ALPHA = 0.10 + edge * 0.53 + hatch * (0.05 + fill * 0.10) + scan * 0.24;
	}
}
