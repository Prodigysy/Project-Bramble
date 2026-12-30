shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float charge = 0.0;
uniform float burst = 0.0;

void vertex() {
	float r = length(UV - 0.5) * 2.24;
	float height = sin(3.14159 * sqrt(burst)) * (1.0 - smoothstep(0.06, 0.74, r));
	VERTEX.y += height * (1.32 + 0.30 * sin(UV.x * 64.0) * cos(UV.y * 57.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.24;
	float r = length(p);
	float a = atan(p.y, p.x + 0.00001);
	float spiral = a * 5.0 + r * 14.0 - charge * 13.0 - burst * 6.0;
	float eddy = sin(spiral + 0.42 * sin(a * 7.0 - r * 9.0));
	float froth = smoothstep(0.1, 0.97, eddy + 0.21 * sin(spiral * 3.0));
	float rim = 1.0 - smoothstep(0.008, 0.044, abs(r - 0.98));
	float foam = 1.0 - smoothstep(0.01, 0.1, abs(r - charge * 0.98 + eddy * 0.022));
	float mask = 1.0 - smoothstep(0.96, 1.0, r);
	if (burst > 0.0) {
		float crest = 1.0 - smoothstep(0.02, 0.23, abs(r - sqrt(burst) + 0.06 * eddy));
		ALBEDO = mix(vec3(0.03, 0.43, 0.46), vec3(0.87, 1.0, 0.98), max(crest, froth));
		ALPHA = mask * (1.0 - burst) * max(crest, 0.49 + froth * 0.51);
	} else {
		vec3 water = mix(vec3(0.012, 0.12, 0.16), vec3(0.13, 0.77, 0.79), froth * 0.76 + foam * 0.24);
		ALBEDO = mix(water, vec3(1.0, 0.20 + 0.48 * charge, 0.10), max(rim, foam * charge));
		ALPHA = max(rim, mask * (0.32 + 0.26 * charge + 0.26 * froth + 0.16 * foam));
	}
}
