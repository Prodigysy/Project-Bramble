shader_type canvas_item;
render_mode unshaded;

float vine_patch(vec2 pixel, vec2 center, vec2 radius) {
	float distance_from_center = length((pixel - center) / radius);
	return 1.0 - smoothstep(0.34, 1.0, distance_from_center);
}

void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	vec4 original = texture(TEXTURE, UV);
	vec2 movement = vec2(0.0);

	float vines = max(
		vine_patch(pixel, vec2(153.0, 787.0), vec2(223.0, 129.0)),
		vine_patch(pixel, vec2(1500.0, 810.0), vec2(236.0, 130.0))
	) * smoothstep(705.0, 758.0, pixel.y);
	vines = max(vines, vine_patch(pixel, vec2(1620.0, 73.0), vec2(127.0, 101.0)));
	vines = max(vines, vine_patch(pixel, vec2(58.0, 72.0), vec2(119.0, 106.0)));
	if (vines > 0.0) {
		float foliage = smoothstep(0.02, 0.10, original.r - original.g) * (1.0 - smoothstep(0.22, 0.40, original.g));
		float sway = TIME * 1.1 + pixel.x * 0.01 + pixel.y * 0.017;
		movement += vec2(sin(sway) * 3.8, cos(sway) * 2.8) * vines * foliage;
	}
	COLOR = dot(movement, movement) > 0.0 ? texture(TEXTURE, UV - movement * TEXTURE_PIXEL_SIZE) : original;
}
