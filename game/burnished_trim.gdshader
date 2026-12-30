shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

void fragment() {
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : COLOR.rgb * COLOR.rgb;
	METALLIC = UV2.x;
	ROUGHNESS = UV2.y;
	SPECULAR = mix(0.32, 0.58, UV2.x);
	EMISSION = ALBEDO * COLOR.a;
}
