shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 tint : source_color;
uniform vec3 glint : source_color;

void fragment() {
	float strand = smoothstep(0.13, 0.96, COLOR.r);
	float tip = sin(UV.y * PI);
	float ridge = 1.0 - abs(UV.x * 2.0 - 1.0);
	float light = strand * (0.21 + 0.29 * tip + ridge * 0.13);
	float silver = smoothstep(0.38, 0.83, glint.r);
	ALBEDO = mix(tint * 0.815, glint, light) * (1.0 - 0.215 * silver);
	ROUGHNESS = 0.43 + 0.23 * (1.0 - ridge);
	SPECULAR = 0.15 - 0.07 * silver;
	float rim = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	EMISSION = glint * (0.045 + 0.128 * rim) * (0.68 + 0.32 * strand);
}
