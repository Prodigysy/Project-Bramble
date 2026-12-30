shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec2 extent;
uniform int style;
uniform float phase;
varying vec2 plane;

void vertex() {
	plane = VERTEX.xz;
}

void fragment() {
	vec2 uv = plane / extent;
	float depth = 0.5 + 0.5 * uv.y;
	float progress = clamp(phase, 0.0, 1.0);
	float decay = clamp(phase - 1.0, 0.0, 1.0);
	float pixel = max(fwidth(plane.x), fwidth(plane.y));
	float dist = min(extent.x - abs(plane.x), extent.y - abs(plane.y));
	float inside = smoothstep(-pixel, pixel, dist);
	float rail = 1.0 - smoothstep(pixel * 0.52, pixel * 1.68, abs(dist));
	float lead = 1.0 - smoothstep(0.0, 0.069, abs(depth - progress));
	float flank = smoothstep(0.11, 0.78, abs(uv.x));
	float ash = max(flank, smoothstep(0.72, 1.0, depth));
	float hit = 0.0;
	if (phase >= 1.0 && style != 1) {
		float edge = style == 0 ? 0.71 - uv.x * uv.x * 0.31 + uv.x * 0.14 : 0.77 - 0.18 * uv.x * uv.x;
		float stroke = depth - edge - decay * 0.25;
		float ridge = abs(stroke);
		if (style == 0) {
			ridge = min(ridge, abs(stroke + 0.147 + uv.x * 0.07));
		} else {
			ridge = min(ridge, abs(stroke + 0.17));
		}
		hit = (1.0 - smoothstep(0.0, 0.063, ridge)) * (1.0 - smoothstep(0.63, 1.0, abs(uv.x)));
	}
	vec3 flame = mix(vec3(0.99, 0.25, 0.12), vec3(1.0, 0.71, 0.33), smoothstep(0.57, 1.0, progress));
	ALBEDO = mix(vec3(0.84, 0.09, 0.03), flame, clamp(rail + lead, 0.0, 1.0));
	ALBEDO = mix(ALBEDO, vec3(1.0, 0.92, 0.73), hit);
	float opacity = rail * (0.50 + progress * 0.33) + inside * (0.053 + ash * 0.095 + lead * 0.24);
	ALPHA = clamp(opacity + hit, 0.0, 1.0) * smoothstep(0.0, 0.13, depth) * smoothstep(0.0, 0.15, progress) * (1.0 - decay);
}
