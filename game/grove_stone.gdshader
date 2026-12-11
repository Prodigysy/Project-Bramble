shader_type spatial;
render_mode cull_disabled;

uniform sampler2D rock : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D slabs : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color;
uniform bool wood = false;
varying vec3 pos;
varying vec3 axis;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	axis = abs(normalize(MODEL_NORMAL_MATRIX * NORMAL));
}

void fragment() {
	vec2 uv = mix(pos.zy, pos.xy, axis.z);
	uv = mix(uv, pos.xz, axis.y);
	vec3 grain = texture(rock, uv * (wood ? vec2(0.52, 1.32) : vec2(0.35))).rgb;
	vec3 cut = texture(slabs, uv * 0.21).rgb;
	float tone = grain.g * 1.21 + cut.g * 1.51;
	float moss = smoothstep(0.29, 0.59, grain.g + cut.g * 0.66) * axis.y;
	vec3 surface = mix(tint.rgb, tint.rgb * vec3(0.91, 1.04, 0.88), moss * 0.42);
	ALBEDO = surface * (0.37 + tone * 0.76) * (0.68 + 0.32 * axis.y);
	ROUGHNESS = 0.89 - moss * 0.23;
	SPECULAR = 0.21;
}
