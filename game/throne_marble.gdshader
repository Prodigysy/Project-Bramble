shader_type spatial;

uniform vec4 stone_color : source_color;
uniform vec2 arena_center;
varying vec2 world_xz;

float grain_at(vec2 point) {
	vec3 value = fract(vec3(point.xyx) * 0.1031);
	value += dot(value, value.yzx + 33.33);
	return fract((value.x + value.y) * value.z);
}

float wear_at(vec2 point) {
	vec2 cell = floor(point);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(mix(grain_at(cell), grain_at(cell + vec2(1.0, 0.0)), f.x),
		mix(grain_at(cell + vec2(0.0, 1.0)), grain_at(cell + 1.0), f.x), f.y);
}

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = world_xz - arena_center;
	float swirl = sin(p.x * 2.3 + p.y * 1.5 + sin(p.y * 2.8) * 0.6 + sin(p.x * 5.3) * 0.17);
	float grain = wear_at(p * 52.0);
	float wear = wear_at(p * 3.8) * 0.66 + wear_at(p * 13.0) * 0.34;
	float vein = pow(max(swirl, 0.0), 19.0) * (0.035 + wear * 0.09);
	float fleck = smoothstep(0.60, 0.78, wear) * smoothstep(0.58, 0.92, grain);
	float contact = length(abs(p) - vec2(3.36, 2.78));
	float perimeter = 1.0 - smoothstep(7.7, 9.0, length(p));
	float shadow = mix(0.52, 1.0, smoothstep(0.36, 1.18, contact)) * mix(0.73, 1.0, perimeter);
	vec3 rose = stone_color.rgb * vec3(1.09, 0.76, 0.92);
	ALBEDO = rose * (0.83 + 0.18 * wear + 0.08 * grain + vein - fleck * 0.14) * shadow;
	ROUGHNESS = mix(0.64, 0.88, wear);
}
