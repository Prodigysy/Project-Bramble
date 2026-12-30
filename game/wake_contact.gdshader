shader_type spatial;
render_mode unshaded, cull_back, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float rr = dot(d, d);
	float soft = 1.0 - smoothstep(0.01, 1.0, rr);
	float core = 1.0 - smoothstep(0.0, 0.21, rr);
	ALBEDO = OUTPUT_IS_SRGB ? vec3(0.046, 0.024, 0.060) : vec3(0.003, 0.002, 0.005);
	ALPHA = soft * soft * 0.47 + core * 0.30;
}
