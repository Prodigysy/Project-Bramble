shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

varying float phase;

void vertex() {
	phase = dot(MODEL_MATRIX[3].xz, vec2(11.7, 7.3));
	vec3 center = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
	POSITION = PROJECTION_MATRIX * vec4(center + VERTEX * length(MODEL_MATRIX[0].xyz), 1.0);
}

void fragment() {
	float t = TIME + phase;
	float flame = 0.96 + 0.051 * sin(t * 4.7) + 0.029 * sin(t * 9.2 + sin(t * 3.2));
	vec2 delta = (UV - 0.5) * 2.0;
	float r = length(delta) / flame;
	float glow = exp(-4.9 * r) * (1.0 - smoothstep(0.58, 0.95, r));
	ALBEDO = mix(vec3(1.0, 0.32, 0.06), vec3(1.0, 0.82, 0.40), exp(-9.0 * r)) * glow * flame;
	ALPHA = 1.0;
}
