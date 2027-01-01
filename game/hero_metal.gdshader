shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

void fragment() {
	vec3 base = OUTPUT_IS_SRGB ? COLOR.rgb : COLOR.rgb * COLOR.rgb;
	float amber = smoothstep(0.047, 0.26, base.r - base.b) * smoothstep(0.17, 0.37, base.g);
	float jewel = (1.0 - amber) * smoothstep(0.085, 0.31, max(base.g, base.r) - min(base.r, base.b));
	float steel = smoothstep(0.42, 0.63, min(base.b, base.g));
	float polished = max(amber, steel);
	float fresnel = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float sky = smoothstep(-0.49, 0.94, NORMAL.y + NORMAL.x * 0.26);
	float lobe = pow(max(0.0, dot(NORMAL, normalize(vec3(-0.49, 0.6, 0.64)))), 19.0);
	vec3 lit = mix(vec3(0.46, 0.65, 0.88), vec3(1.0, 0.74, 0.42), amber);
	ALBEDO = base * mix(0.83, 1.04, sky);
	METALLIC = mix(0.18, 0.68, polished);
	ROUGHNESS = mix(0.46, 0.32, polished) - 0.078 * jewel;
	SPECULAR = 0.39;
	EMISSION = lit * polished * (0.034 + 0.12 * sky + 0.22 * fresnel * fresnel + 0.27 * lobe) + base * jewel * (0.23 + 0.19 * fresnel);
}
