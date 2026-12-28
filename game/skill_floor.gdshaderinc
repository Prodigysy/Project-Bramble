uniform vec4 shelf;
uniform vec4 deck_transform;
uniform vec4 platforms[3];

float surface_lift(vec2 world) {
	if (shelf.w > 0.5) {
		vec2 delta = world - deck_transform.xy;
		vec2 local = vec2(dot(delta, deck_transform.zw), dot(delta, vec2(-deck_transform.w, deck_transform.z)));
		vec2 edge = abs(local) - shelf.xy;
		return shelf.z * (1.0 - smoothstep(0.06, 0.56, max(edge.x, edge.y)));
	}
	if (shelf.z == 0.0) {
		return 0.0;
	}
	float lift = 1.0 - smoothstep(1.33, 1.78, distance(world, shelf.xy));
	for (int i = 0; i < 3; i++) {
		vec2 offset = abs(world - platforms[i].xy) - platforms[i].zw;
		float step_height = 1.0 - smoothstep(0.01, 0.42, max(offset.x, offset.y));
		lift = max(lift, step_height * (i == 0 ? 0.78 : 1.0));
	}
	return lift * shelf.z;
}
