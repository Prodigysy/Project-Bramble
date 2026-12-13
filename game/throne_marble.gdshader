shader_type spatial;

uniform vec4 stone_color : source_color;
uniform vec2 arena_center;
uniform sampler2D slate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 world_xz;

float grain_at(vec2 point) {
	vec3 value = fract(vec3(point.xyx) * 0.1031);
	value += dot(value, value.yzx + 33.33);
	return fract((value.x + value.y) * value.z);
}

float wear_at(vec2 point) {
	vec2 cell = floor(point);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(mix(grain_at(cell), grain_at(cell + vec2(1.0, 0.0)), f.x),
		mix(grain_at(cell + vec2(0.0, 1.0)), grain_at(cell + 1.0), f.x), f.y);
}

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = world_xz - arena_center;
	float swirl = sin(p.x * 2.3 + p.y * 1.5 + sin(p.y * 2.8) * 0.6 + sin(p.x * 5.3) * 0.17);
	float grain = wear_at(p * 26.0);
	float wear = wear_at(p * 3.8) * 0.66 + wear_at(p * 13.0) * 0.34;
	float vein = pow(max(swirl, 0.0), 19.0) * (0.035 + wear * 0.09);
	float fleck = smoothstep(0.60, 0.78, wear) * smoothstep(0.58, 0.92, grain);
	vec2 offset = abs(p) - vec2(3.36, 2.78);
	float contact = length(offset);
	float cast = length(vec2(offset.x * 1.45, (p.y - sign(p.y) * 2.78 - 0.54) * 0.65));
	float rim = smoothstep(6.7, 9.0, length(p));
	float shadow = (0.24 + 0.76 * smoothstep(0.38, 1.19, contact)) * (0.63 + 0.37 * smoothstep(0.2, 1.68, cast));
	vec3 grain_color = texture(slate, p * vec2(0.127, 0.154) + wear * 0.019).rgb;
	vec3 stone = mix(stone_color.rgb, vec3(0.266, 0.239, 0.268), 0.61);
	float fracture = abs(grain_color.g - 0.36 + 0.08 * swirl);
	float quartz = 1.0 - smoothstep(0.0, max(0.009, fwidth(fracture)), fracture);
	stone += vec3(0.047, 0.038, 0.033) * quartz * smoothstep(0.27, 0.72, wear);
	float facet = smoothstep(0.14, 0.66, grain_color.g);
	float aperture = abs(fract((p.x + 0.18 * p.y) * 0.53 + 0.5) - 0.5);
	float rays = (1.0 - smoothstep(0.23, 0.45, aperture)) * (1.0 - smoothstep(1.7, 4.1, abs(p.x + p.y * 0.18)));
	float reflection = rays * (1.0 - smoothstep(-8.1, 0.9, p.y)) * (0.35 + wear * 0.61);
	ALBEDO = stone * vec3(1.05, 0.95, 1.02) * (0.68 + facet * 0.21 + 0.16 * wear + 0.07 * grain + vein - fleck * 0.14) * shadow * (1.0 - rim * 0.29);
	EMISSION = vec3(0.225, 0.073, 0.094) * reflection * shadow;
	ROUGHNESS = mix(0.37, 0.67, wear);
	SPECULAR = 0.34;
}
