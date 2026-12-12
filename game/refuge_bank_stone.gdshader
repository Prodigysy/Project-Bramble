shader_type spatial;
render_mode cull_disabled;

uniform sampler2D rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tone : source_color = vec4(1.0);
uniform bool bedding = false;
uniform bool dressed = false;
varying vec3 world_position;
varying vec3 world_normal;

float grain(vec2 p) {
	vec3 value = fract(vec3(p.xyx) * 0.1031);
	value += dot(value, value.yzx + 33.33);
	return fract((value.x + value.y) * value.z);
}

float noise_at(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(grain(i), grain(i + vec2(1, 0)), f.x),
		mix(grain(i + vec2(0, 1)), grain(i + vec2(1)), f.x), f.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 weights = pow(abs(n), vec3(5.0));
	weights /= max(dot(weights, vec3(1.0)), 0.0001);
	vec3 p = world_position;
	float ledge = p.y * 1.18 + p.z * 0.18 + p.x * 0.10;
	vec2 front_uv = vec2(p.x, ledge);
	vec2 side_uv = vec2(p.z, ledge * 0.93);
	float tiling = bedding ? 0.47 : 0.43;
	vec3 stone = texture(rock, side_uv * tiling).rgb * weights.x
		+ texture(rock, p.xz * tiling).rgb * weights.y
		+ texture(rock, front_uv * tiling).rgb * weights.z;
	float wet = 1.0 - smoothstep(-1.52, -0.70, p.y);
	float patch = noise_at(p.xz * 1.1 + p.y * vec2(0.42, 0.78));
	float fragments = noise_at(p.xz * 4.7 - p.y * vec2(1.64, 0.66));
	float facing_up = smoothstep(-0.02, 0.74, n.y);
	float cover = clamp(max(facing_up, bedding ? 0.28 : 0.15) * 0.29 + patch * 0.59
		+ fragments * 0.22 + COLOR.r * 0.13 - wet * 0.17, 0.0, 1.0);
	float moss = smoothstep(0.68, 0.88, cover + 0.11 * (fragments - 0.5));
	float value = dot(stone, vec3(0.299, 0.587, 0.114));
	float strata_height = dot(p, vec3(-0.34, 2.8, 0.65)) + patch * 0.43 + fragments * 0.08;
	float seam = 1.0 - smoothstep(0.033, 0.105, abs(fract(strata_height) - 0.5));
	float striation = seam * smoothstep(0.19, 0.66, patch) * (1.0 - facing_up * 0.56);
	vec3 green = mix(vec3(0.115, 0.146, 0.087), vec3(0.30, 0.315, 0.154), fragments);
	green *= 0.76 + value * 0.65 + patch * 0.20;
	vec3 strata = stone * tone.rgb * (0.79 + COLOR.g * 0.34 - striation * 0.26);
	if (dressed) {
		strata = mix(stone, vec3(value * 1.28), 0.57) * tone.rgb * (0.73 + COLOR.g * 0.46);
	}
	if (!bedding) {
		strata *= vec3(0.93, 0.99, 1.09) * (1.0 - striation * 0.34);
	}
	vec3 color = mix(strata, green, moss * 0.67);
	color *= mix(vec3(1.0), vec3(0.62, 0.71, 0.73), wet);
	ALBEDO = color;
	ROUGHNESS = mix(0.86, 0.27, wet) + moss * 0.06 + striation * 0.04;
	float relief = value * 0.067 + fragments * moss * 0.014 - striation * 0.020;
	vec3 sx = dFdx(VERTEX);
	vec3 sy = dFdy(VERTEX);
	vec3 tx = cross(sy, NORMAL);
	vec3 ty = cross(NORMAL, sx);
	float det = dot(sx, tx);
	NORMAL = normalize(NORMAL * (abs(det) + 0.000001) - sign(det) * (dFdx(relief) * tx + dFdy(relief) * ty));
}
