shader_type spatial;

varying vec2 tile_position;

void vertex() {
	tile_position = VERTEX.xz * 2.0;
}

void fragment() {
	float radius = length(tile_position);
	float angle = atan(tile_position.y, tile_position.x + 0.000001);
	float ring = floor(radius * 5.0);
	float count = 8.0 + ring * 4.0;
	float segment = (angle / TAU + 0.5) * count + mod(ring, 2.0) * 0.5;
	float radial_edge = abs(fract(radius * 5.0 + 0.5) - 0.5) / 5.0;
	float joint = abs(fract(segment + 0.5) - 0.5) * TAU * radius / count;
	float mortar = smoothstep(0.001, 0.005, min(radial_edge, joint));
	float tint = fract(sin(dot(vec2(ring, floor(segment)), vec2(15.71, 32.17))) * 5923.7);
	vec3 stone = mix(vec3(0.27, 0.20, 0.23), vec3(0.32, 0.25, 0.28), tint);
	ALBEDO = mix(stone * 0.68, stone, mortar);
	float petal = abs(radius - (0.17 + 0.055 * cos(angle * 6.0)));
	float inlay = min(petal, min(abs(radius - 0.238), abs(radius - 0.934)));
	ALBEDO = mix(ALBEDO, vec3(0.53, 0.39, 0.24), 1.0 - smoothstep(0.001, 0.0035, inlay));
	ROUGHNESS = 0.86;
}
