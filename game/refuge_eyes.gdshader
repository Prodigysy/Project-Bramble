shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform float blink;
uniform vec2 glance;
uniform vec3 iris : source_color;
uniform vec3 skin : source_color;

void fragment() {
	vec3 base = COLOR.rgb;
	bool eye = COLOR.a < 0.465;
	float gloss = 0.0;
	if (eye) {
		float arc = pow(max(0.0, 1.0 - UV.x * UV.x), 0.78);
		vec2 local = vec2(UV.x * 2.45, (UV.y - 0.342) * 1.55 * arc) - glance;
		float radius = length(local);
		float ring = 1.0 - smoothstep(0.87, 1.03, radius);
		float pupil = 1.0 - smoothstep(0.38, 0.47, radius);
		float spoke = cos(atan(local.y, local.x + 0.0001) * 29.0) * 0.086;
		vec3 hue = iris * (0.65 + 0.38 * UV.y + spoke) * (1.0 - 0.76 * smoothstep(0.71, 0.91, radius));
		base = vec3(0.62, 0.48, 0.422) * (0.68 + 0.32 * sin(PI * UV.y)) * (0.98 - 0.47 * UV.x * UV.x);
		base = mix(base, mix(hue, vec3(0.018, 0.011, 0.009), pupil), ring);
		float seam = blink * 1.04 - 0.024;
		float lid = 1.0 - smoothstep(seam - 0.021, seam + 0.045, UV.y);
		float line = 1.0 - smoothstep(0.017, 0.10, abs(UV.y - seam));
		base = mix(base, skin * (0.72 + 0.23 * UV.y), lid);
		base = mix(base, vec3(0.043, 0.016, 0.008), line * smoothstep(0.03, 0.21, blink));
		gloss = (1.0 - smoothstep(0.054, 0.235, length(local + vec2(0.31, 0.23)))) * (1.0 - lid);
	}
	float enamel = 1.0 - smoothstep(0.61, 0.71, COLOR.a);
	ALBEDO = base;
	ROUGHNESS = eye ? 0.31 + 0.22 * blink : 0.54;
	SPECULAR = eye ? 0.25 : 0.19;
	EMISSION = base * (0.13 + 0.28 * enamel) + vec3(0.94, 0.86, 0.75) * gloss;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
