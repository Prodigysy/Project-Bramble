shader_type spatial;

uniform sampler2D skin : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 hero = vec3(-1000.0);
uniform float scorch = 0.0;
uniform float charge = 0.0;
uniform float ward = 0.0;
uniform float bloom = 0.0;
uniform float living = 0.0;
varying vec3 hero_view;
varying float height;

void vertex() {
	hero_view = (VIEW_MATRIX * vec4(hero, 1.0)).xyz;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec3 delta = VERTEX - hero_view;
	float gap = length(delta.xy * vec2(1.24, 1.0));
	if (delta.z > -0.46 && gap < 1.26) {
		float mask = fract(52.982 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711, 0.0058388))));
		if (smoothstep(0.65, 1.26, gap) < mask) {
			discard;
		}
	}
	vec3 pigment = texture(skin, UV).rgb;
	vec3 dye = OUTPUT_IS_SRGB ? pigment * pigment : pigment;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.3);
	float ember = smoothstep(0.07, 0.43, dye.r - dye.b * 1.25) * smoothstep(0.0, 0.25, dye.r - dye.g);
	float jade = smoothstep(0.013, 0.24, dye.g - dye.r) * smoothstep(0.0, 0.19, dye.b);
	float pulse = 0.81 + 0.19 * sin(TIME * 3.8 - height * 2.0);
	float aura = clamp(0.046 + 1.07 * edge + ember * 0.36, 0.0, 1.0);
	vec3 lit = mix(dye * (1.04 + 0.18 * living), vec3(1.0, 0.79, 0.53), scorch);
	vec3 glow = dye * (0.16 + 0.17 * living + pulse * (jade * 1.15 + ember * (0.09 + living * 0.38 + bloom * 1.2)) + scorch);
	glow += vec3(1.0, 0.19, 0.042) * aura * charge * 0.86;
	glow += vec3(0.088, 0.74, 0.66) * edge * ward * pulse;
	glow += vec3(0.37, 0.063, 0.012) * aura * bloom * pulse;
	float opacity = 1.0 - smoothstep(0.12, 3.8, -height);
	ALBEDO = (OUTPUT_IS_SRGB ? sqrt(lit) : lit) * opacity;
	METALLIC = clamp((dye.r - dye.b) * (1.0 - living), 0.0, 0.34);
	ROUGHNESS = 0.76 - 0.24 * ember - 0.14 * jade;
	EMISSION = (OUTPUT_IS_SRGB ? sqrt(glow) : glow) * opacity;
}
