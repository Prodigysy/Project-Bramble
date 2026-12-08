shader_type spatial;

uniform sampler2D trail_mask : filter_linear_mipmap, repeat_disable;
uniform vec2 terrain_origin;
uniform vec2 altar_center;
uniform vec2 garden_center;
uniform vec2 portal_center;
const vec2 TERRAIN_SIZE = vec2(49.28, 27.72);
varying vec2 ground;

float hash_cell(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * 0.1031);
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float detail(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash_cell(cell), hash_cell(cell + vec2(1.0, 0.0)), f.x),
		mix(hash_cell(cell + vec2(0.0, 1.0)), hash_cell(cell + 1.0), f.x), f.y
	);
}

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 local = (ground - terrain_origin) / TERRAIN_SIZE + 0.5;
	float variation = detail(ground * 1.15);
	float plaza = 1.0 - smoothstep(2.15, 2.74, distance(ground, altar_center) + (variation - 0.5) * 0.48);
	float route = max(texture(trail_mask, local).r, plaza);
	float grain = detail(ground * 32.0);
	float worn = smoothstep(0.12, 0.86, route + (detail(ground * 7.0) - 0.5) * 0.34);
	vec3 meadow = mix(vec3(0.058, 0.105, 0.065), vec3(0.146, 0.222, 0.105), variation);
	meadow *= 0.82 + 0.33 * detail(ground * vec2(28.0, 12.0)) + grain * 0.12;
	vec3 soil = mix(vec3(0.145, 0.104, 0.067), vec3(0.265, 0.193, 0.116), variation);
	vec2 gravel_cell = ground * 18.0;
	float chip = hash_cell(floor(gravel_cell));
	float shape = length((fract(gravel_cell) - vec2(fract(chip * 6.7), chip)) * vec2(1.1, 1.9));
	float gravel = (1.0 - smoothstep(0.13, 0.28, shape)) * step(0.54, chip);
	soil *= 0.88 + 0.22 * grain + gravel * 0.44;
	soil = mix(soil, soil * vec3(1.11, 1.09, 1.03), plaza);
	float damp = 1.0 - smoothstep(2.0, 4.65, length((ground - garden_center) * vec2(0.91, 1.0)) + (variation - 0.5) * 0.95);
	vec3 earth = mix(vec3(0.047, 0.052, 0.042), vec3(0.113, 0.097, 0.078), variation);
	earth *= 0.82 + 0.32 * grain + gravel * 0.28;
	float old_stone = 1.0 - smoothstep(0.33, 1.27, distance(ground, portal_center) + (variation - 0.5) * 0.44);
	ALBEDO = mix(mix(mix(meadow, soil, worn), earth, damp * 0.9), earth * vec3(1.08, 1.06, 1.15), old_stone);
	ROUGHNESS = 0.94;
}
