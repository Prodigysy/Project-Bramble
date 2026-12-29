shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world.xz + world.y * vec2(-0.49, 0.83);
	vec2 grit = texture(grain, uv * 0.71).rg;
	float patina = texture(grain, uv * vec2(0.35, 0.22)).r;
	float lamp = 1.0 - COLOR.a;
	float metal = smoothstep(0.08, 0.4, COLOR.r - COLOR.b) * (1.0 - lamp);
	vec3 tint = COLOR.rgb * mix(clamp(0.56 + grit.r * 0.60 + patina * 0.36, 0.59, 1.19), 1.0, lamp);
	tint = OUTPUT_IS_SRGB ? tint : pow(tint, vec3(2.2));
	ALBEDO = tint;
	METALLIC = metal * 0.44;
	ROUGHNESS = clamp(0.765 - metal * 0.36 + (grit.g - 0.5) * 0.26 - lamp * 0.32, 0.18, 0.93);
	float pulse = 0.051 * sin(TIME * 4.1 + world.x * 2.0) + 0.034 * sin(TIME * 8.3 + world.z * 3.2);
	EMISSION = tint * lamp * (1.21 + pulse);
}
