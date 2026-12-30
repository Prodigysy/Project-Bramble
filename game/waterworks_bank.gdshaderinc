uniform sampler2D silt : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D slate : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 world_position;
varying vec3 world_normal;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(41.73, 127.18))) * 15973.71);
}

float noise_at(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(grain(i), grain(i + vec2(1.0, 0.0)), f.x),
		mix(grain(i + vec2(0.0, 1.0)), grain(i + vec2(1.0)), f.x), f.y);
}

vec2 tile(vec2 uv) {
	return 1.0 - abs(fract(uv * 0.5) * 2.0 - 1.0);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 p = world_position.xz;
	vec3 facing = pow(abs(normalize(world_normal)), vec3(3.0));
	facing /= facing.x + facing.y + facing.z;
	float deposits = noise_at(p * 1.07) * 0.66 + noise_at(p * 5.2) * 0.34;
	vec3 earth = texture(silt, tile(p * 0.182 + vec2(0.17, 0.41))).rgb;
	vec3 rock_top = texture(slate, tile(p * 0.38 + vec2(0.55, 0.38))).rgb;
	vec2 side = mix(world_position.zy, world_position.xy, facing.z / max(facing.x + facing.z, 0.001));
	vec3 rock_side = texture(slate, tile(side * vec2(0.49, 0.77) + vec2(0.24, 0.53))).rgb;
	vec3 stone = mix(rock_side, rock_top, facing.y) * vec3(0.85, 0.88, 0.88);
	float soil = smoothstep(0.26, 0.62, COLOR.r * 0.70 + deposits * 0.40);
	soil *= 0.48 + 0.52 * facing.y;
	float moss = smoothstep(0.49, 0.76, deposits * 0.78 + facing.y * 0.22) * COLOR.r;
	float wet = (1.0 - smoothstep(-0.49, -0.10, world_position.y + (deposits - 0.5) * 0.21));
	vec3 bank = mix(stone, earth * vec3(0.97, 0.94, 0.87), soil);
	bank = mix(bank, bank * vec3(0.68, 0.84, 0.59), moss * 0.66);
	bank *= 0.88 + 0.24 * noise_at(p * 33.0);
	ALBEDO = bank * mix(0.77, 1.03, COLOR.g) * mix(vec3(1.0), vec3(0.55, 0.68, 0.66), wet * 0.69);
#ifdef SHORELINE
	float blend = smoothstep(0.06, 0.96, COLOR.b + (deposits - 0.5) * 0.32);
	ALBEDO *= mix(vec3(0.56, 0.48, 0.41), vec3(0.87, 0.83, 0.78), blend);
	ALPHA = blend;
#endif
	ROUGHNESS = mix(0.92, 0.53, wet);
}
