shader_type canvas_item;
render_mode unshaded;

uniform sampler2D banner_atlas : source_color, filter_linear, repeat_disable;
uniform vec4 atlas_region;
uniform vec2 padding;
uniform float phase_offset;

vec4 fabric_at(vec2 point) {
	if (any(lessThan(point, vec2(0.0))) || any(greaterThan(point, vec2(1.0)))) {
		return vec4(0.0);
	}
	vec4 sample_color = texture(banner_atlas, atlas_region.xy + point * atlas_region.zw);
	sample_color.a = clamp((sample_color.a - 0.004) / 0.996, 0.0, 1.0);
	return sample_color;
}

void fragment() {
	vec2 point = (UV - padding) / (vec2(1.0) - padding * 2.0);
	float height = clamp(point.y, 0.0, 1.0);
	float freedom = pow(clamp((height - 0.12) / 0.88, 0.0, 1.0), 1.55);
	float wave = TIME * 1.74 - height * 4.7 + phase_offset;
	point.x -= (sin(wave) * 0.084 + sin(wave * 1.8 + point.x * 3.1) * 0.027) * freedom;
	point.y -= cos(wave) * 0.015 * freedom;

	vec4 cloth = fabric_at(point);
	float shadow = fabric_at(point - vec2(0.038, 0.012)).a * 0.37 * (1.0 - cloth.a);
	float opacity = cloth.a + shadow;
	float lighting = 0.87 + sin(wave + point.x * 4.0) * 0.09 * freedom;
	vec3 shaded = cloth.rgb * lighting;
	COLOR = vec4((shaded * cloth.a + vec3(0.065, 0.035, 0.040) * shadow) / max(opacity, 0.001), opacity);
}
