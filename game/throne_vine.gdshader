shader_type canvas_item;
render_mode unshaded;

uniform sampler2D original_art : source_color, filter_linear, repeat_disable;
uniform sampler2D clean_floor : source_color, filter_linear, repeat_disable;
uniform vec4 patch_rect;
uniform bool foreground = false;

const vec2 ART_SIZE = vec2(1672.0, 941.0);

float floor_weight(vec2 pixel) {
	float edge = min(pixel.x, ART_SIZE.x - pixel.x);
	return smoothstep(697.0, 741.0, pixel.y) * (1.0 - smoothstep(528.0, 610.0, edge));
}

float tip_weight(vec2 pixel, vec2 tip, vec2 radius) {
	return 1.0 - smoothstep(0.28, 1.0, length((pixel - tip) / radius));
}

vec4 extract_vines(vec2 pixel) {
	vec2 point = pixel / ART_SIZE;
	vec3 original = texture(original_art, point).rgb;
	vec3 cleaned = texture(clean_floor, point).rgb;
	vec3 backdrop = mix(original, cleaned, floor_weight(pixel));
	vec3 difference = original - backdrop;
	// Find an opacity that can reproduce the original artwork over the reconstructed floor.
	vec3 opacity_needed = max(difference / max(vec3(1.0) - backdrop, vec3(0.0001)),
			-difference / max(backdrop, vec3(0.0001)));
	float opacity = min(max(max(opacity_needed.r, opacity_needed.g), opacity_needed.b), 1.0);
	vec3 paint = backdrop + difference / max(opacity, 0.0001);
	return vec4(clamp(paint, vec3(0.0), vec3(1.0)), opacity);
}

void fragment() {
	vec2 pixel = patch_rect.xy + UV * patch_rect.zw;
	if (foreground) {
		float tip = max(
			tip_weight(pixel, vec2(508.0, 810.0), vec2(75.0, 39.0)),
			tip_weight(pixel, vec2(387.0, 812.0), vec2(55.0, 27.0))
		);
		tip = max(tip, tip_weight(pixel, vec2(1144.0, 845.0), vec2(69.0, 48.0)));
		tip = max(tip, tip_weight(pixel, vec2(1271.0, 862.0), vec2(75.0, 40.0)));
		float sway = TIME * 1.3 + pixel.x * 0.007;
		vec2 movement = vec2(sin(sway) * 3.6, cos(sway) * 2.8) * tip;
		COLOR = extract_vines(pixel - movement);
	} else {
		COLOR = vec4(texture(clean_floor, pixel / ART_SIZE).rgb, floor_weight(pixel));
	}
}
