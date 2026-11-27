shader_type canvas_item;
render_mode unshaded;

float flicker(float phase) {
	return sin(TIME * 5.1 + phase) * 0.52
			+ sin(TIME * 9.4 + phase * 1.7) * 0.30
			+ sin(TIME * 15.3 - phase * 0.8) * 0.18;
}

float falloff(vec2 pixel, vec2 center, vec2 radius) {
	return 1.0 - smoothstep(0.12, 1.0, length((pixel - center) / radius));
}

vec3 flame(vec2 pixel, vec2 center, float height) {
	float mask = falloff(pixel, center, vec2(7.0, height));
	float wick = 1.0 - smoothstep(0.0, height * 0.65, pixel.y - center.y);
	float phase = center.x * 0.077;
	float lean = sin(TIME * 7.3 + phase) * 1.25;
	float rise = sin(TIME * 10.7 + phase) * 1.05;
	return vec3(vec2(lean, rise) * wick, flicker(phase) * 0.18) * mask;
}

void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	vec3 flames = vec3(0.0);
	float candlelight = 0.0;
	if (pixel.y > 364.0 && pixel.y < 696.0) {
		if (pixel.x > 105.0 && pixel.x < 420.0) {
			flames += flame(pixel, vec2(322.0, 480.0), 14.0);
			flames += flame(pixel, vec2(340.5, 504.5), 9.0);
			flames += flame(pixel, vec2(357.0, 528.0), 7.0);
			flames += flame(pixel, vec2(246.0, 620.0), 13.0);
			flames += flame(pixel, vec2(222.0, 641.0), 8.0);
			candlelight = falloff(pixel, vec2(303.0, 504.0), vec2(104.0, 128.0)) * flicker(1.0)
					+ falloff(pixel, vec2(244.0, 634.0), vec2(126.0, 64.0)) * flicker(4.2) * 0.82;
		} else if (pixel.x > 1237.0 && pixel.x < 1576.0) {
			flames += flame(pixel, vec2(1353.0, 481.0), 14.0);
			flames += flame(pixel, vec2(1335.5, 503.0), 9.0);
			flames += flame(pixel, vec2(1504.0, 621.0), 13.0);
			flames += flame(pixel, vec2(1485.0, 641.0), 8.0);
			flames += flame(pixel, vec2(1469.0, 645.0), 7.0);
			flames += flame(pixel, vec2(1529.0, 642.0), 7.0);
			candlelight = falloff(pixel, vec2(1367.0, 505.0), vec2(105.0, 128.0)) * flicker(2.7)
					+ falloff(pixel, vec2(1472.0, 635.0), vec2(103.0, 65.0)) * flicker(5.3) * 0.82;
		}
	}

	vec4 art = texture(TEXTURE, UV - flames.xy * TEXTURE_PIXEL_SIZE);
	float warm_light = candlelight * (1.0 - smoothstep(670.0, 696.0, pixel.y));
	vec3 warmth = vec3(0.14, 0.082, 0.039) * warm_light;
	vec3 glow = vec3(1.0, 0.76, 0.43) * flames.z * smoothstep(0.37, 0.8, art.r);
	COLOR = vec4(art.rgb * (vec3(1.0) + warmth) + glow, art.a);
}
