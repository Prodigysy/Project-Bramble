float stroke(float distance_to_line, float width, float aa) {
	return 1.0 - smoothstep(width, width + aa, abs(distance_to_line));
}

vec4 strike_trace(vec2 uv, vec2 extent, float time, bool is_ranged, float claw_count) {
	float x = (uv.x - 0.5) * 2.0;
	float y = uv.y;
	float side = abs(x);
	float half_width = extent.x * 0.5;
	float aa = clamp(fwidth(x) * 0.85, 0.008, 0.08);
	float ay = clamp(fwidth(y), 0.003, 0.045);
	float flare = smoothstep(0.73, 1.0, time);
	float fade = smoothstep(0.0, 0.19, y);
	float soft = smoothstep(0.0, 0.26, 1.0 - side) * smoothstep(0.0, 0.16, 1.0 - y);
	float body = (0.16 + 0.15 * time + flare * 0.08) * fade * (0.28 + 0.72 * soft);
	float light = 0.0;
	float haze = 0.0;
	float head = 0.12 + time * 0.85;
	if (is_ranged) {
		float beat = y * clamp(extent.y * 0.58, 3.0, 7.0) - time * 1.6;
		float spear = abs(fract(beat + 0.30 * side) - 0.5);
		float wings = stroke(spear, 0.012, ay * 6.0) * (1.0 - smoothstep(0.22, 0.74, side));
		float spine = stroke(x, 0.018, aa) * (0.42 + 0.58 * (1.0 - smoothstep(head, head + 0.1, y)));
		float barb = y - head + side * 0.105;
		float point = stroke(barb, 0.005, ay * 2.0) * (1.0 - smoothstep(0.34, 0.91, side));
		float filament = side - (0.94 - 0.35 * sin(y * 3.14159));
		float rails = stroke(filament, 0.014, aa) * (0.38 + 0.40 * smoothstep(0.32, 0.5, fract(beat)));
		light = max(max(0.77 * wings, spine), max(point, rails));
		haze = exp(-abs(barb) * 24.0) * (1.0 - side) + 0.31 * exp(-side * 4.0);
	} else {
		float arc = y + 0.19 * x * x;
		float front = arc - head;
		float envelope = smoothstep(0.05, 0.45, y) * (1.0 - smoothstep(0.93, 1.02, arc));
		float spread = 0.39 + 0.59 * y;
		float tooth = (x + (1.0 - y) * (1.0 - y) * 0.32) / spread * claw_count * 0.5;
		float slash = abs(fract(tooth + 0.5) - 0.5);
		float taper = smoothstep(0.08, 0.58, y) * (1.0 - smoothstep(0.64, 0.96, arc));
		float scars = stroke(slash, 0.058 * taper, aa * claw_count * 0.5) * envelope;
		float crescent = stroke(front, 0.012 * (1.0 - side), ay * 1.5) * (1.0 - smoothstep(0.7,1.0,side));
		float rim = stroke(arc - 0.978, 0.006, ay) * (0.46 + 0.26 * side);
		light = max(max(rim, crescent), scars * (0.36 + 0.59 * (1.0 - smoothstep(0.0,0.12,front))));
		haze = exp(-abs(front) * 13.0) * (1.0 - side * 0.76) + 0.34 * exp(-slash * 6.0) * envelope;
	}
	float margins = length(vec2((0.94 - side) * half_width, (0.95 - y) * extent.y));
	float corner = 1.0 - smoothstep(0.0, 0.105, margins);
	light = max(light, corner * 0.72);
	light *= fade;
	vec3 red = mix(vec3(0.55,0.038,0.068), vec3(0.95,0.16,0.065), time);
	vec3 ember = mix(vec3(1.0,0.36,0.12), vec3(1.0,0.85,0.49), flare);
	vec3 color = mix(red, ember, clamp(light + 0.30 * haze,0.0,1.0));
	color = mix(color, vec3(1.0,0.94,0.72), smoothstep(0.85,1.0,light));
	return vec4(color, min(0.97, body + 0.73 * light + 0.24 * haze * fade));
}
