shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D flecks : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
}

void fragment() {
	vec2 field = local_point.xz;
	float radius = length(field);
	float theta = atan(field.y, field.x);
	vec2 uv = field + 0.19 * local_point.y;
	float mottle = texture(flecks, uv * 0.73).g;
	float grain = texture(flecks, uv * 2.95).r;
	float verdigris = smoothstep(0.28, 0.56, mottle + 0.35 * grain);
	float outer = smoothstep(0.553, 0.617, radius);
	float lobe = pow(0.5 + 0.5 * cos(24.0 * theta + 4.2 * radius), 4.0);
	float trace = 1.0 - smoothstep(0.003, 0.011, abs(radius - 0.556));
	float emboss = smoothstep(0.13, 0.47, radius) * lobe * (1.0 - outer);
	vec3 dark = mix(vec3(0.168, 0.094, 0.055), vec3(0.091, 0.194, 0.167), verdigris);
	vec3 alloy = mix(dark, vec3(0.54, 0.329, 0.153), 0.25 + 0.30 * outer + 0.31 * trace + 0.19 * emboss);
	vec3 coat = alloy * (0.65 + 0.53 * mottle + 0.43 * grain);
	ALBEDO = OUTPUT_IS_SRGB ? coat : coat * coat;
	METALLIC = 0.66 - 0.23 * verdigris;
	ROUGHNESS = clamp(0.54 + 0.16 * verdigris - 0.29 * grain - 0.08 * emboss, 0.29, 0.72);
	SPECULAR = 0.42;
	EMISSION = ALBEDO * (0.068 + 0.34 * trace);
}
