shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 front_left;
uniform vec3 front_right;
uniform vec3 hind_left;
uniform vec3 hind_right;
uniform bool animal = false;

varying vec2 tile;

void vertex() {
	tile = VERTEX.xz;
}

float print_at(vec3 foot) {
	vec2 gap = (tile - foot.xz) / (animal ? vec2(0.113, 0.145) : vec2(0.156, 0.245));
	float height = smoothstep(0.043, 0.255, foot.y);
	float d = dot(gap, gap);
	float dark = exp(-d * 2.8) * 0.64 + exp(-d * 0.63) * 0.22;
	return dark * (1.0 - height);
}

void fragment() {
	float contact = print_at(front_left) + print_at(front_right);
	if (animal) {
		contact += print_at(hind_left) + print_at(hind_right);
	}
	vec2 radius = animal ? vec2(0.255, 0.52) : vec2(0.40, 0.33);
	vec2 distance_2d = tile / radius;
	float shade = 0.28 * exp(-dot(distance_2d, distance_2d) * 1.37);
	ALBEDO = vec3(0.024, 0.017, 0.023);
	ALPHA = clamp(contact + shade, 0.0, 0.77);
}
