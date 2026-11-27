shader_type canvas_item;
render_mode unshaded;

vec2 banner_wind(vec2 pixel, vec3 ink, bool right_banner) {
	float taper = smoothstep(275.0, 413.0, pixel.y);
	float center_x = right_banner ? mix(1423.0, 1434.0, taper) : mix(255.0, 252.0, taper);
	float half_width = mix(34.0, 12.0, taper);
	float inside = 1.0 - smoothstep(half_width - 9.0, half_width, abs(pixel.x - center_x));
	float loose_cloth = smoothstep(131.0, 347.0, pixel.y) * (1.0 - smoothstep(386.0, 414.0, pixel.y));
	float red_share = (ink.r - ink.g) / max(ink.r, 0.003);
	float fabric = smoothstep(0.25, 0.43, red_share);
	float ripple = TIME * 1.7 - pixel.y * 0.025 + (right_banner ? 2.1 : 0.0);
	return vec2(sin(ripple) * 4.8, cos(ripple) * 1.5) * inside * loose_cloth * fabric;
}

float vine_patch(vec2 pixel, vec2 center, vec2 radius) {
	float distance_from_center = length((pixel - center) / radius);
	return 1.0 - smoothstep(0.34, 1.0, distance_from_center);
}

void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	vec4 original = texture(TEXTURE, UV);
	vec2 movement = vec2(0.0);
	if (pixel.y > 131.0 && pixel.y < 414.0) {
		if (pixel.x > 220.0 && pixel.x < 291.0) {
			movement = banner_wind(pixel, original.rgb, false);
		} else if (pixel.x > 1388.0 && pixel.x < 1460.0) {
			movement = banner_wind(pixel, original.rgb, true);
		}
	}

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
