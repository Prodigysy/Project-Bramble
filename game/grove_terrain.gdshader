shader_type spatial;

uniform sampler2D trail_mask : filter_linear_mipmap, repeat_disable;
uniform sampler2D silt : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D shale : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D shade : filter_linear, repeat_disable;
uniform vec2 banks;
uniform vec4 progress;
uniform float drained;
uniform vec3 footstep;
uniform vec2 terrain_origin;
uniform vec2 altar_center;
uniform vec2 garden_center;
uniform vec2 portal_center;
uniform vec2 roots_center;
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
	vec2 gate_delta = ground - portal_center;
	float refraction = progress.w * (1.0 - smoothstep(0.44, 1.83, length(gate_delta)));
	vec2 distortion = vec2(sin(ground.y * 22.0 - TIME * 3.2), cos(ground.x * 17.0 + TIME * 3.9)) * refraction;
	vec2 local = (ground + distortion * 0.08 - terrain_origin) / TERRAIN_SIZE + 0.5;
	float variation = detail(ground * 0.67 + distortion * 0.12);
	float plaza = 1.0 - smoothstep(2.15, 2.74, distance(ground, altar_center) + (variation - 0.5) * 0.48);
	vec2 bend = vec2(variation - 0.5, detail(ground * 1.36 + 3.8) - 0.5);
	float route = max(texture(trail_mask, local + bend * 0.48 / TERRAIN_SIZE).r, plaza);
	float grain = detail(ground * 32.0);
	float worn = smoothstep(0.12, 0.86, route + (detail(ground * 7.0) - 0.5) * 0.34);
	float moss = smoothstep(0.31, 0.72, detail(ground * 1.32) * 0.52 + variation * 0.48);
	vec3 meadow = mix(vec3(0.081, 0.098, 0.091), vec3(0.11, 0.138, 0.105), moss);
	meadow *= 0.75 + 0.32 * detail(ground * vec2(17.0, 24.0)) + grain * 0.18;
	vec3 soil = mix(vec3(0.159, 0.136, 0.115), vec3(0.218, 0.191, 0.164), variation);
	vec2 gravel_cell = ground * 18.0;
	float chip = hash_cell(floor(gravel_cell));
	float shape = length((fract(gravel_cell) - vec2(fract(chip * 6.7), chip)) * vec2(1.1, 1.9));
	float gravel = (1.0 - smoothstep(0.13, 0.28, shape)) * step(0.54, chip);
	soil *= 0.88 + 0.22 * grain + gravel * 0.44;
	soil = mix(soil, soil * vec3(1.11, 1.09, 1.03), plaza);
	float damp = 1.0 - smoothstep(2.0, 4.65, length((ground - garden_center) * vec2(0.91, 1.0)) + (variation - 0.5) * 0.95);
	vec3 earth = mix(vec3(0.065, 0.066, 0.078), vec3(0.128, 0.113, 0.109), variation);
	earth *= 0.82 + 0.32 * grain + gravel * 0.28;
	float old_stone = 1.0 - smoothstep(0.33, 1.27, distance(ground, portal_center) + (variation - 0.5) * 0.44);
	float roots = 1.0 - smoothstep(2.4, 6.7, length((ground - roots_center) * vec2(0.82, 1.1)));
	float edge = min(abs(ground.x - banks.x), abs(ground.x - banks.y));
	float shore = 1.0 - smoothstep(0.0, 1.36, edge + variation * 0.41);
	float shadow = texture(shade, local).r;
	vec2 warp = vec2(variation, moss) * 0.085;
	vec3 mud = texture(silt, ground * 0.18 + distortion * 0.014 + warp * 0.32).rgb;
	vec3 stone = texture(shale, ground * vec2(0.22, 0.27) + warp * 0.24).rgb;
	float veins = smoothstep(0.12, 0.29, stone.g);
	vec3 forest = mix(meadow * vec3(1.0, 0.88, 0.91), vec3(0.119, 0.134, 0.144), variation * 0.64);
	vec3 base = mix(forest, soil, worn);
	base = mix(base, earth * vec3(1.07, 1.09, 1.21), max(damp, old_stone));
	base = mix(base, vec3(0.135, 0.143, 0.152), max(roots, shore) * (1.0 - worn * 0.57) * 0.82);
	base *= 0.64 + mud.g * 0.73 + stone.g * 0.56;
	base *= 1.0 - 0.43 * shadow;
	float fern = smoothstep(0.17, 0.62, moss * 0.56 + variation * 0.52 - worn);
	base += vec3(0.009, 0.021, 0.013) * fern * (1.0 - damp);
	base += vec3(0.064, 0.047, 0.029) * worn * (1.0 - 0.6 * shadow);
	vec2 paving = ground * vec2(2.6, 3.5) + bend * 0.15;
	paving.x += floor(paving.y) * 0.5;
	vec2 joint = abs(fract(paving) - 0.5);
	float paving_mask = (1.0 - smoothstep(0.35, 0.51, max(joint.x, joint.y))) * worn * smoothstep(0.50, 0.79, variation + grain * 0.14);
	base = mix(base, vec3(0.22, 0.218, 0.20) * (0.32 + stone.g + hash_cell(floor(paving)) * 0.55), paving_mask * 0.53);
	float sun = detail(ground * 0.51 + sin(TIME * 0.38 + ground.y * 1.7) * 0.053) + 0.32 * moss;
	base *= mix(0.91, 1.185, smoothstep(0.31, 0.95, sun));
	float verge = (1.0 - smoothstep(0.018, 0.22, abs(route - 0.44))) * smoothstep(0.36, 0.82, grain + variation * 0.27);
	base = mix(base, vec3(0.31, 0.245, 0.142), 0.26 * verge);
	float glade = smoothstep(0.33, 0.77, detail(ground * 0.29 + vec2(0.014, -0.02) * TIME + bend * 0.11));
	base += vec3(0.014, 0.021, 0.018) * glade * (1.0 - shadow);
	base *= mix(vec3(1.0), vec3(1.16, 1.28, 1.12), progress.z * (1.0 - worn));
	float marsh = max(roots * (1.0 - 0.47 * drained), damp);
	float wet = max(marsh, shore * 0.61);
	float depression = detail(ground * vec2(0.82, 1.23) + warp * 1.7);
	float level = depression * 0.65 + variation * 0.27 + stone.g * 0.18 + grain * 0.046;
	float contour = level - (0.915 - wet * 0.272 + plaza * 0.19 + worn * 0.065);
	float pool = smoothstep(-0.009, 0.009, contour);
	float rim = smoothstep(-0.097, 0.002, contour);
	base *= 1.0 - rim * 0.25;
	base += vec3(0.053, 0.061, 0.073) * wet * veins * (1.0 - rim);
	vec2 drop = ground * vec2(0.61, 0.73);
	float phase = fract(TIME * 0.39 + hash_cell(floor(drop)));
	float radius = length(fract(drop) - 0.5);
	float wave = radius - phase * 0.47;
	float rings = sin(wave * 113.0) * (1.0 - smoothstep(0.0, 0.095, abs(wave))) * (1.0 - phase);
	float step_wave = distance(ground, footstep.xy) - footstep.z * 1.34;
	rings += sin(step_wave * 74.0) * (1.0 - smoothstep(0.0, 0.16, abs(step_wave))) * (1.0 - footstep.z);
	vec2 mirror = ground + vec2(0.05 * sin(ground.y * 34.0 + TIME * 1.7) + rings * 0.09, 0.0);
	float sky = smoothstep(0.26, 0.78, detail(mirror * vec2(3.1, 1.3)) * 0.63 + detail(mirror * 7.4) * 0.37);
	vec3 water = mix(vec3(0.098, 0.113, 0.124), vec3(0.251, 0.354, 0.398), sky);
	water *= (0.86 + smoothstep(0.0, 0.066, contour) * 0.14) * (1.0 - shadow * 0.73);
	water += vec3(0.16, 0.2, 0.23) * max(0.0, rings);
	ALBEDO = mix(base, water, pool);
	float radius_to_gate = distance(ground, portal_center);
	float gate = (1.0 - smoothstep(0.18, 2.67, radius_to_gate + bend.y * 0.38)) * (0.13 + progress.w * 0.79);
	float strand = abs(moss * 0.31 + variation + 0.22 * stone.g - 0.72);
	float gold = smoothstep(0.0, 0.06, progress.x) * (1.0 - smoothstep(progress.x * 32.0, progress.x * 32.0 + 1.5, distance(ground, altar_center)));
	float path_edge = min(abs(route - 0.43), strand);
	float thread = (1.0 - smoothstep(0.001, 0.034, path_edge)) * worn;
	EMISSION = vec3(0.36, 0.062, 0.59) * gate * (0.72 + 0.12 * sin(TIME * 2.4 - radius_to_gate * 6.0))
		+ vec3(0.98, 0.65, 0.18) * gold * (0.23 * thread + 0.038 * worn)
		+ vec3(0.047, 0.017, 0.068) * damp * (1.0 - progress.y)
		+ vec3(0.062, 0.088, 0.108) * pool * sky;
	ROUGHNESS = mix(0.93, 0.19, rim);
	SPECULAR = mix(0.23, 0.52, pool);
}
