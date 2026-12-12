shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec4 tint : source_color;
varying float phase;

void vertex() {
	phase = dot(MODEL_MATRIX[3].xz, vec2(3.21, 7.72));
}

void fragment() {
	float t = TIME + phase;
	float r = length((UV - 0.5) * 2.0);
	float pulse = 0.91 + 0.047 * sin(t * 4.7) + 0.042 * sin(t * 8.6);
	float light = exp(-4.3 * r) * (1.0 - smoothstep(0.65, 1.0, r));
	ALBEDO = tint.rgb * light * pulse;
	ALPHA = 1.0;
}
