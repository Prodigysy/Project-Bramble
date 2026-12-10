shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float emergence = 1.0;
uniform float ward = 0.0;
uniform float impact = 0.0;
uniform float clock = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float radius = length(p);
	float angle = atan(p.y, p.x + 0.00001);
	float growth = pow(max(sin(emergence * 3.141593), 0.0), 0.72);
	float tendril = angle * 5.0 - 4.7 * radius + clock * 0.9;
	float sprouts = smoothstep(0.65, 0.91, cos(tendril)) * smoothstep(0.11, 0.33, radius);
	sprouts *= 1.0 - smoothstep(emergence * 0.22 + 0.45, emergence * 0.30 + 0.59, radius);

	float fan = angle * 3.0 - clock * 0.82;
	float leaf = 0.62 + 0.14 * cos(fan) + 0.038 * sin(2.0 * fan);
	float petal = 1.0 - smoothstep(0.014, 0.060, abs(radius - leaf));
	petal *= smoothstep(-0.15, 0.68, cos(fan + 1.45));
	float echo = 1.0 - smoothstep(0.026, 0.083, abs(radius - (0.90 - impact * 0.44)));
	float halo = 1.0 - smoothstep(0.08, 0.90, radius);
	float bright = growth * sprouts + ward * petal + impact * echo * 0.55;

	ALBEDO = mix(vec3(0.28, 0.16, 0.33), vec3(0.74, 0.58, 0.82), clamp(bright, 0.0, 1.0));
	ALPHA = clamp(bright * 0.84 + halo * (growth * 0.14 + ward * 0.06), 0.0, 0.85);
}
