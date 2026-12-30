shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D finish : filter_linear_mipmap_anisotropic;

void fragment() {
	vec3 base = texture(paint, UV).rgb;
	vec2 orm = texture(finish, UV).gb;
	float surface = OUTPUT_IS_SRGB ? base.r : sqrt(base.r);
	float bare = smoothstep(0.20, 0.48, surface) * UV2.x;
	float hair = smoothstep(0.38, 0.86, UV2.y) * (1.0 - bare);
	float gild = smoothstep(0.09, 0.46, orm.y) * (1.0 - bare);
	vec3 dye = mix(vec3(0.78, 0.808, 0.886), vec3(1.2, 0.945, 0.56), gild);
	dye = mix(dye, vec3(0.732, 0.731, 0.728), bare);
	dye = mix(dye, vec3(0.59, 0.665, 0.835), hair);
	ALBEDO = base * (OUTPUT_IS_SRGB ? dye : dye * dye);
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = mix(mix(0.75, 0.52, hair), 0.105, bare);
	ROUGHNESS = mix(mix(clamp(orm.x * 0.92, 0.34, 0.84), 0.535, hair), 0.66, bare);
	ROUGHNESS = mix(ROUGHNESS, 0.34, gild);
	METALLIC = mix(orm.y, 0.56, gild) * (1.0 - bare);
	SPECULAR = mix(0.34, 0.19, bare);
	float angle = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float distance_mix = (1.0 - smoothstep(0.16, 0.4, abs(PROJECTION_MATRIX[1].y))) * 0.70;
	float edge = smoothstep(0.4 - distance_mix * 0.17, 0.94, angle);
	vec3 sheen = mix(vec3(0.21, 0.49, 0.58), vec3(0.94, 0.67, 0.32), smoothstep(-0.2, 0.7, NORMAL.x));
	sheen = mix(sheen, mix(vec3(0.372, 0.847, 0.95), vec3(1.0, 0.827, 0.473), smoothstep(-0.15, 0.75, NORMAL.x)), distance_mix);
	float lift = (edge * (0.32 + distance_mix * 0.30) + distance_mix * (0.076 + 0.064 * hair)) * (1.0 - 0.75 * bare);
	EMISSION = (OUTPUT_IS_SRGB ? sheen : sheen * sheen) * lift;
}
