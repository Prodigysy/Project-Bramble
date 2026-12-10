shader_type spatial;
render_mode cull_disabled;

varying float flank;
varying float along;

void vertex() {
	along = UV.y;
	flank = UV.x;
	float phase = dot(MODEL_MATRIX[3].xz, vec2(0.73, 1.49));
	float tail = 1.0 - smoothstep(0.06, 0.90, along);
	VERTEX.x += sin(TIME * 8.5 + phase - along * 9.0) * (0.024 + tail * 0.15);
	VERTEX.y += cos(TIME * 4.4 + phase + along * 5.0) * 0.027;
}

void fragment() {
	float lateral = sin(flank * 6.2831853) * 0.5 + 0.5;
	float spots = smoothstep(0.55, 0.89, sin(along * 120.0 - flank * 16.0) * sin(flank * 31.0));
	float line = 1.0 - smoothstep(0.08, 0.22, abs(lateral - 0.57));
	ALBEDO = mix(vec3(0.14, 0.31, 0.22), vec3(0.61, 0.71, 0.45), lateral * 0.60 + line * 0.17);
	ALBEDO *= 0.91 + spots * 0.15;
	EMISSION = vec3(0.13, 0.30, 0.20) * line * 0.29;
	ROUGHNESS = 0.38;
	METALLIC = 0.10;
}
