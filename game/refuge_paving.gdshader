shader_type spatial;

uniform vec4 tone : source_color = vec4(0.32, 0.29, 0.25, 1.0);
uniform bool timber = false;
uniform sampler2D stone_detail : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 world_point;

float grain(vec2 p) {
	vec3 value = fract(vec3(p.xyx) * 0.1031);
	value += dot(value, value.yzx + 33.33);
	return fract((value.x + value.y) * value.z);
}

float noise_at(vec2 p) {
	vec2 i = floor(p);
	vec2 w = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(grain(i), grain(i + vec2(1, 0)), w.x),
		mix(grain(i + vec2(0, 1)), grain(i + vec2(1)), w.x), w.y);
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_point.xz;
	float weather = noise_at(p * 0.61);
	float erosion = noise_at(p * 8.3);
	if (timber) {
		vec2 plank = p / vec2(3.18, 0.31);
		plank.x += grain(vec2(floor(plank.y), 4.0));
		vec2 edge = min(fract(plank), 1.0 - fract(plank));
		float seams = smoothstep(0.007, 0.039, min(edge.y, edge.x * 2.0));
		float fibers = noise_at(p * vec2(1.9, 47.0) + weather);
		float boards = grain(floor(plank));
		ALBEDO = tone.rgb * (0.50 + seams * (0.33 + 0.31 * boards) + fibers * 0.18);
		ROUGHNESS = 0.64 + weather * 0.27;
	} else {
		vec2 tile = p / 6.05;
		vec2 uv = abs(fract(tile * 0.5) * 2.0 - 1.0);
		vec3 rock = texture(stone_detail, uv).rgb;
		float damp = smoothstep(0.52, 0.81, weather * 0.72 + erosion * 0.28);
		vec3 stone = rock * mix(vec3(1.10), tone.rgb * 2.17, 0.18);
		stone *= mix(vec3(1.0), vec3(0.71, 0.78, 0.73), damp * 0.85);
		ALBEDO = stone;
		ROUGHNESS = 0.85 - 0.25 * damp;
	}
}
