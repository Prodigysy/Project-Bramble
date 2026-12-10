shader_type spatial;
render_mode cull_disabled;

uniform vec4 dye : source_color = vec4(0.35, 0.13, 0.12, 1.0);
uniform vec4 embroidery : source_color = vec4(0.63, 0.44, 0.25, 1.0);
varying vec3 world_point;

float stroke(float value, float width) {
	return 1.0 - smoothstep(width * 0.38, width, abs(value));
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x + 0.00001);
	float rim = max(abs(p.x), abs(p.y));
	float edging = stroke(rim - 0.895, 0.018) + stroke(rim - 0.974, 0.012);
	float border = smoothstep(0.88, 0.90, rim) * (1.0 - smoothstep(0.962, 0.979, rim));
	float woven_vines = stroke(abs(p.y) - (0.935 + 0.019 * sin(p.x * 56.0)), 0.012);
	woven_vines = max(woven_vines, stroke(abs(p.x) - (0.935 + 0.019 * sin(p.y * 48.0)), 0.012));
	float crest = stroke(r - (0.26 + 0.11 * cos(a * 6.0)), 0.012);
	crest += stroke(r - (0.33 + 0.087 * cos(a * 6.0 + 1.0)), 0.008) * 0.65;
	crest += stroke(r - 0.47, 0.010) * 0.44 + stroke(r - 0.51, 0.008) * 0.43;
	float branch = stroke(r - (0.65 + 0.11 * sin(a * 8.0)), 0.011) * 0.55;
	branch *= (1.0 - smoothstep(0.70, 0.86, rim));
	float thread = 0.95 + sin(world_point.x * 518.0) * sin(world_point.z * 456.0) * 0.05;
	float wear = sin(world_point.z * 5.2 + sin(world_point.x * 3.64)) * 0.044;
	ALBEDO = mix(dye.rgb * (0.74 + wear + thread * 0.29), embroidery.rgb, clamp(edging * 0.76 + border * woven_vines * 0.64 + crest * 0.65 + branch, 0.0, 0.88));
	ROUGHNESS = 0.98;
}
