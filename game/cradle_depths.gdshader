shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 current = vec2(0.005, -0.003) * TIME;
	float f = texture(grain, world * 0.019 + current).r;
	float w = texture(grain, world * 0.033 + f * 0.14 - current * 0.61).r;
	float drift = texture(grain, world * 0.071 + w * 0.11 + vec2(current.y, current.x)).r;
	vec3 mist = mix(vec3(0.057, 0.039, 0.078), vec3(0.198, 0.048, 0.069), clamp(0.03 + w * f * 1.17, 0.0, 1.0));
	mist += vec3(0.080, 0.034, 0.056) * smoothstep(0.39, 0.75, (drift * 0.41 + w * 0.59));
	ALBEDO = OUTPUT_IS_SRGB ? mist : pow(mist, vec3(2.2));
}
