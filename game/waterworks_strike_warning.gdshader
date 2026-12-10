shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec2 footprint = vec2(1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
varying vec2 local_point;

void vertex() {
	local_point = VERTEX.xz;
}

void fragment() {
	vec2 p = local_point + footprint * 0.5;
	vec2 margin = min(p, footprint - p);
	float boundary = min(margin.x, margin.y);
	float edge = 1.0 - smoothstep(0.035, 0.11, boundary);
	float lengthwise = clamp(p.y / footprint.y, 0.0, 1.0);
	float front = 1.0 - smoothstep(0.024, 0.10, abs(lengthwise - progress));
	float charge = 1.0 - smoothstep(progress - 0.2, progress + 0.06, lengthwise);
	float sparks = smoothstep(0.48, 0.64, sin(24.0 * p.y - progress * 9.0) * 0.5 + 0.5);
	float side = 1.0 - smoothstep(0.08, min(0.31, footprint.x * 0.3), margin.x);
	float corner = 1.0 - smoothstep(0.10, 0.25, margin.y);
	float trim = edge * (0.54 + corner * 0.22 + sparks * 0.18);
	float wake = front * (0.09 + side * 0.25);
	vec3 ember = vec3(0.79, 0.21, 0.073);
	vec3 hot = vec3(1.0, 0.66, 0.30);
	ALBEDO = mix(ember, hot, max(trim, front * 0.58));
	ALPHA = (0.045 + 0.075 * charge + trim * 0.78 + wake) * mix(0.49, 1.0, progress);
}
