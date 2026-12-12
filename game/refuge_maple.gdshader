shader_type spatial;
render_mode cull_disabled;

uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D leaf : source_color, filter_linear_mipmap, repeat_disable;
varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
	vec3 pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wind = sin(TIME * 0.83 + pos.z * 1.3) + sin(TIME * 1.33 + pos.x * 2.7) * 0.36;
	VERTEX.xz += vec2(0.034, 0.016) * wind * smoothstep(1.6, 5.4, VERTEX.y);
}

void fragment() {
	if (PROJECTION_MATRIX[3][3] > 0.5) {
		vec2 offset = (VERTEX.xy - vec2(0.0, 0.51)) * vec2(1.0, 0.76);
		float radius = dot(offset, offset);
		if (radius < 1.96) {
			float threshold = fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584))));
			if (threshold >= smoothstep(0.43, 1.96, radius)) {
				discard;
			}
		}
	}
	float light = smoothstep(0.45, 5.1, local_point.y);
	if (COLOR.a < 0.5) {
		vec4 spray = texture(leaf, UV);
		if (spray.a < 0.39) {
			discard;
		}
		ALBEDO = COLOR.rgb * spray.rgb * (0.91 + light * 0.52);
		EMISSION = ALBEDO * (0.09 + light * 0.16);
		ROUGHNESS = 0.71;
	} else {
		float grain = texture(bark, local_point.xz * 1.7 + local_point.y * vec2(0.14, 0.27)).g;
		ALBEDO = COLOR.rgb * (0.37 + grain * 1.41);
		ALBEDO *= mix(vec3(0.53, 0.74, 0.58), vec3(0.93, 0.95, 0.97), smoothstep(0.05, 2.4, local_point.y));
		ROUGHNESS = 0.93;
	}
}
