shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 base_tone : source_color = vec3(0.9, 0.69, 0.59);

void fragment() {
	vec3 base = texture(pigment, UV).rgb;
	float correction = smoothstep(0.10, 0.68, COLOR.r) * (1.0 - smoothstep(0.42, 0.72, base.r));
	base = mix(base, base_tone, correction);
	float skin = smoothstep(0.19, 0.52, base.r) * smoothstep(0.04, 0.25, base.g);
	float shadow = COLOR.g;
	vec3 flush = vec3(1.0, 0.94, 0.91);
	vec3 warmth = mix(vec3(1.0), flush, skin * COLOR.b);
	vec3 shade = mix(vec3(1.0), vec3(0.59, 0.53, 0.50), shadow);
	ALBEDO = base * tint * warmth * shade;
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = mix(0.65, 0.38, skin) * (1.0 - correction);
	ROUGHNESS = mix(0.51, 0.64, skin) + 0.09 * shadow;
	SPECULAR = mix(0.32, 0.27, skin);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
