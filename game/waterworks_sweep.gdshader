shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform bool jet = false;
uniform bool striking = false;
uniform vec2 footprint = vec2(5.0625, 3.75);

#include "res://game/strike_trace.gdshaderinc"

void fragment() {
	vec2 ground = (UV - vec2(0.5, 0.0)) * footprint;
	vec2 margins = min(UV, 1.0 - UV) * footprint;
	float angle = atan(ground.x, max(0.015, ground.y));
	float distance_from_boss = length(ground);
	if (jet && striking) {
		float offset = (progress - UV.y) * footprint.y;
		float foam = sin(ground.x * 17.0 + offset * 9.0) * 0.07 + sin(ground.x * 5.0 - offset * 4.0) * 0.11;
		float crest = 1.0 - smoothstep(0.04, 0.46, abs(offset - foam));
		float spray = smoothstep(0.30, 0.98, sin(ground.x * 34.0 + sin(ground.y * 9.0) + progress * 19.0));
		float wake = smoothstep(-0.15, 0.14, offset) * (1.0 - smoothstep(0.23, 2.2, offset));
		ALBEDO = mix(vec3(0.035, 0.31, 0.32), vec3(0.79, 1.0, 0.93), crest + spray * 0.28);
		ALPHA = max(crest, wake * (0.50 + spray * 0.37)) * smoothstep(0.0, 0.15, margins.x);
	} else if (striking) {
		float blade = mix(-1.30, 1.30, smoothstep(0.0, 1.0, sqrt(progress)));
		float along_blade = angle - blade;
		float streak = 1.0 - smoothstep(0.05, 0.48, abs(along_blade));
		float trail = smoothstep(-1.10, -0.10, along_blade) * (1.0 - smoothstep(0.05, 0.34, along_blade));
		float tips = 1.0 - smoothstep(0.065, 0.22, abs(distance_from_boss - 3.23));
		float width = smoothstep(0.37, 1.19, distance_from_boss) * (1.0 - smoothstep(3.35, 3.96, distance_from_boss));
		ALBEDO = mix(vec3(0.65, 0.23, 0.10), vec3(1.0, 0.87, 0.58), max(streak * 0.67, trail * tips));
		ALPHA = max(streak * width * 0.58, trail * width * (0.17 + 0.72 * tips)) * (1.0 - smoothstep(0.59, 1.0, progress));
	} else {
		vec4 trace = strike_trace(UV, footprint, progress, jet, 3.0);
		ALBEDO = trace.rgb;
		ALPHA = trace.a;
	}
}
