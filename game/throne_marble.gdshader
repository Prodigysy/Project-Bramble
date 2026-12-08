shader_type spatial;

uniform vec4 stone_color : source_color;
uniform vec2 arena_center;
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = world_xz - arena_center;
	float swirl = sin(p.x * 2.3 + p.y * 1.5 + sin(p.y * 2.8) * 0.6 + sin(p.x * 5.3) * 0.17);
	float grain = fract(sin(dot(floor(p * 71.0), vec2(12.54, 46.38))) * 43758.54);
	float vein = pow(max(swirl, 0.0), 22.0) * 0.08;
	float contact = length(abs(p) - vec2(3.36, 2.78));
	float perimeter = 1.0 - smoothstep(7.7, 9.0, length(p));
	float shadow = mix(0.52, 1.0, smoothstep(0.36, 1.18, contact)) * mix(0.73, 1.0, perimeter);
	vec3 rose = stone_color.rgb * vec3(1.09, 0.76, 0.92);
	ALBEDO = rose * (0.93 + 0.08 * grain + vein) * shadow;
	ROUGHNESS = 0.77;
}
