shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float life : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float along = 1.0 - UV.y;
	float end = smoothstep(0.0, 0.025, along) * (1.0 - smoothstep(0.91, 1.0, along));
	float flow = sin(along * 72.0 - TIME * 36.0 + UV.x * 17.0);
	float spray = sin(along * 145.0 - TIME * 53.0 - UV.x * 33.0);
	float pulse = (0.72 + 0.28 * smoothstep(0.0, 0.17, life)) * (1.0 - smoothstep(0.76, 1.0, life));
	float filament = smoothstep(0.12, 0.80, 0.50 + flow * 0.34 + spray * 0.16);
	ALBEDO = mix(vec3(0.23, 0.68, 0.53), vec3(0.77, 0.98, 0.85), filament);
	ALPHA = (0.25 + 0.59 * filament) * end * pulse;
}
