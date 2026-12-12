shader_type spatial;
render_mode cull_disabled;
uniform vec2 hero;

void vertex() {
	vec3 pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 away = pos.xz - hero;
	float force = 1.0 - smoothstep(0.06, 0.79, length(away));
	float phase = TIME * 1.6 + dot(pos.xz, vec2(1.7, 0.65));
	vec2 wind = vec2(sin(phase) * 0.14, cos(phase * 0.87) * 0.06);
	vec2 bend = wind + away * force * 2.5;
	VERTEX.xz += vec2(dot(MODEL_MATRIX[0].xz, bend), dot(MODEL_MATRIX[2].xz, bend)) * VERTEX.y;
	VERTEX.y *= 1.0 - force * 0.52;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.88;
}
