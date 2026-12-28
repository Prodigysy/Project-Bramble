shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 ink : source_color;
uniform vec3 highlight : source_color;

void fragment() {
	float t = clamp(UV.x, 0.0, 1.0);
	float span = UV.y;
	float head = smoothstep(0.0, 0.13, t);
	float tail = (1.0 - t) * (1.0 - t);
	float lip = 0.91 - 0.14 * t * t;
	float dist = abs(span - lip);
	float bevel = 1.0 - smoothstep(0.0, 0.048, dist);
	float hair = 1.0 - smoothstep(0.0, 0.018, abs(span - lip + 0.115 + 0.07 * t));
	float grain = sin(span * 56.0 - t * 9.0 + 1.8 * sin(10.0 * t + span * 26.0));
	float wash = smoothstep(0.06 + t * 0.52, lip, span) * (1.0 - smoothstep(lip, 1.0, span));
	float glow = bevel + hair * (0.25 + 0.24 * sin(t * 9.0));
	ALBEDO = mix(ink, highlight, clamp(0.14 * wash + glow, 0.0, 1.0));
	ALPHA = head * (0.22 * tail + 0.78 * (1.0 - t)) * (0.78 * glow + wash * (0.35 + grain * 0.062));
}
