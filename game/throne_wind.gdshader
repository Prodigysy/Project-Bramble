shader_type canvas_item;
render_mode unshaded;

vec2 banner_wind(vec2 pixel, float center_x, float phase) {
	float side = 1.0 - smoothstep(35.0, 66.0, abs(pixel.x - center_x));
	float hem = smoothstep(110.0, 430.0, pixel.y);
	float below = 1.0 - smoothstep(439.0, 464.0, pixel.y);
	float ripple = TIME * 2.0 - pixel.y * 0.025 + phase;
	return vec2(sin(ripple) * 9.0, cos(ripple) * 2.6) * side * hem * below;
}

float vine_patch(vec2 pixel, vec2 center, vec2 radius) {
	float distance_from_center = length((pixel - center) / radius);
	return 1.0 - smoothstep(0.34, 1.0, distance_from_center);
}

void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	vec2 movement = vec2(0.0);
	if (pixel.x < 355.0 || pixel.x > 1310.0) {
		float phase = pixel.x < 355.0 ? 0.0 : 2.1;
		float center_x = pixel.x < 355.0 ? 255.0 : 1425.0;
		movement += banner_wind(pixel, center_x, phase);
	}

	float vines = max(
		vine_patch(pixel, vec2(153.0, 787.0), vec2(223.0, 129.0)),
		vine_patch(pixel, vec2(1500.0, 810.0), vec2(236.0, 130.0))
	);
	vines = max(vines, vine_patch(pixel, vec2(1535.0, 78.0), vec2(155.0, 100.0)));
	vines = max(vines, vine_patch(pixel, vec2(95.0, 76.0), vec2(179.0, 106.0)));
	if (vines > 0.0) {
		vec3 ink = texture(TEXTURE, UV).rgb;
		float foliage = smoothstep(0.02, 0.10, ink.r - ink.g) * (1.0 - smoothstep(0.22, 0.40, ink.g));
		float sway = TIME * 1.1 + pixel.x * 0.01 + pixel.y * 0.017;
		movement += vec2(sin(sway) * 3.8, cos(sway) * 2.8) * vines * foliage;
	}
	COLOR = texture(TEXTURE, UV - movement * TEXTURE_PIXEL_SIZE);
}
