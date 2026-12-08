shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float charge : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.12;
	float radius = length(p);
	float angle = atan(p.y, p.x + 0.00001);
	float edge = 1.0 - smoothstep(0.009, 0.026, abs(radius - 1.0));
	float gaps = smoothstep(0.15, 0.40, cos(angle * 28.0) + charge * 1.05);
	float orbit = dot(vec2(cos(angle), sin(angle)), vec2(cos(charge * TAU * 1.28), sin(charge * TAU * 1.28)));
	float head = pow(max(orbit, 0.0), 16.0);
	float contraction = mix(0.91, 0.16, charge);
	float ripple = (1.0 - smoothstep(0.012, 0.066, abs(radius - contraction))) * sin(PI * charge);
	float embers = pow(max(cos(angle * 53.0 - charge * 9.0), 0.0), 6.0);
	float cinders = embers * (1.0 - smoothstep(0.03, 0.065, abs(radius - 0.89 - sin(angle * 11.0) * 0.042)));
	float wash = (1.0 - smoothstep(0.68, 0.98, radius)) * (0.024 + charge * 0.105);
	float glow = (1.0 - smoothstep(0.02, 0.073, abs(radius - 1.0))) * (0.12 + head * 0.23);
	float urgency = smoothstep(0.65, 1.0, charge);
	vec3 crimson = vec3(0.84, 0.035, 0.067);
	vec3 ember = vec3(1.0, 0.45, 0.12);
	ALBEDO = mix(crimson, ember, clamp(head * 0.83 + urgency * 0.36 + ripple * 0.27, 0.0, 1.0));
	ALPHA = clamp(wash + glow + edge * gaps * (0.64 + head * 0.34) + cinders * (0.26 + urgency * 0.30) + ripple * 0.28, 0.0, 1.0);
}
