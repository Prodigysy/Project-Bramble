shader_type spatial;

uniform vec2 footstep = vec2(-100.0);
uniform float step_age = 2.0;
uniform int surface_kind = 1;
uniform sampler2D ground_mask : filter_linear, repeat_disable;
uniform sampler2D floodplain_silt : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D floodplain_stone : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 map_size = vec2(128.0, 78.0);
uniform vec4 stone_tint : source_color = vec4(0.40, 0.39, 0.35, 1.0);
uniform vec4 silt_tint : source_color = vec4(0.36, 0.30, 0.23, 1.0);
uniform vec4 slate_tint : source_color = vec4(0.29, 0.32, 0.31, 1.0);
uniform vec4 moss_tint : source_color = vec4(0.24, 0.29, 0.18, 1.0);
uniform vec4 bronze_tint : source_color = vec4(0.60, 0.44, 0.25, 1.0);
varying vec3 world_point;
varying float top_face;

struct Surface {
	vec3 color;
	float height;
	float roughness;
};

float grain(vec2 p) {
	vec3 hash = fract(vec3(p.xyx) * 0.1031);
	hash += dot(hash, hash.yzx + 33.33);
	return fract((hash.x + hash.y) * hash.z);
}

float mottling(vec2 p) {
	vec2 tile = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(grain(tile), grain(tile + vec2(1.0, 0.0)), f.x),
		mix(grain(tile + vec2(0.0, 1.0)), grain(tile + vec2(1.0, 1.0)), f.x), f.y
	);
}

float box_distance(vec2 p, vec2 half_size, float corner) {
	vec2 q = abs(p) - half_size + vec2(corner);
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - corner;
}

Surface stone_face(vec2 p, vec2 along_edges, vec2 tile, vec2 grain_data, bool arena) {
	float worn = grain_data.x;
	float grit = grain_data.y;
	float edge = min(along_edges.x, along_edges.y);
	float wear = grain(tile + vec2(12.0, -17.0));
	float chipping = smoothstep(0.52, 0.88, mottling(p * 12.1)) * (0.023 + 0.030 * wear);
	float corner = (1.0 - smoothstep(0.049, 0.145, length(along_edges))) * (0.034 + wear * 0.052);
	float relief = smoothstep(0.002, 0.019 + chipping * 0.58 + corner * 0.56, edge);
	float patina = mottling(p * 0.74) * 0.52 + worn * 0.30 + grit * 0.18;
	float moss = smoothstep(0.54, 0.77, patina + (1.0 - relief) * 0.13);
	vec3 rock = mix(stone_tint.rgb, slate_tint.rgb, wear * 0.50);
	rock *= 0.68 + wear * 0.32 + worn * 0.20 + grit * 0.30;
	float angle = wear * 6.2831853;
	float cleft = dot(p, vec2(cos(angle), sin(angle))) * 3.8 + worn * 0.17;
	float fracture = (1.0 - smoothstep(0.011, 0.053, abs(fract(cleft) - 0.59)))
		* smoothstep(0.64, 0.91, mottling(p * 3.14 + vec2(21.3))) * step(0.53, wear);
	vec3 mortar = mix(silt_tint.rgb, slate_tint.rgb, patina * 0.51) * (0.79 + grit * 0.21);
	rock = mix(rock, moss_tint.rgb, moss * (arena ? 0.22 : 0.57));
	rock *= 1.0 - fracture * 0.25;
	Surface result;
	result.color = mix(mortar, rock, relief);
	result.height = relief * (0.009 + wear * 0.005 + worn * 0.006 - fracture * 0.006);
	result.roughness = mix(0.97, 0.72 + patina * 0.20, relief);
	return result;
}

Surface flagstones(vec2 p, vec2 sizes, vec2 grain_data, bool arena) {
	float worn = grain_data.x;
	vec2 courses = (p + vec2(worn, mottling(p.yx * 4.77)) * 0.051) / sizes;
	float row = floor(courses.y);
	float along = courses.x + (arena ? mod(row, 2.0) * 0.50 : grain(vec2(row, 29.0)) * 0.83);
	float column = floor(along);
	float variation = arena ? 0.12 : 0.41;
	float seam = column + grain(vec2(column, row)) * variation;
	column -= 1.0 - step(seam, along);
	float left = column + grain(vec2(column, row)) * variation;
	float right = column + 1.0 + grain(vec2(column + 1.0, row)) * variation;
	vec2 along_edges = vec2(min(along - left, right - along) * sizes.x, min(fract(courses.y), 1.0 - fract(courses.y)) * sizes.y);
	return stone_face(p, along_edges, vec2(column, row), grain_data, arena);
}

Surface ring_paving(vec2 p, vec2 center, float radius, vec2 grain_data) {
	vec2 offset = p - center;
	float course = (radius + grain_data.x * 0.049) / 0.68;
	float row = floor(course);
	float span = 6.2831853 * (row + 0.5) * 0.68;
	float count = max(6.0, floor(span / 0.83));
	float angle = atan(offset.y, offset.x) / 6.2831853;
	float column = (angle + 0.5) * count + mod(row, 2.0) * 0.50;
	vec2 edges = min(fract(vec2(column, course)), 1.0 - fract(vec2(column, course))) * vec2(span / count, 0.68);
	edges.x = mix(1.0, edges.x, smoothstep(0.28, 0.72, radius));
	return stone_face(p, edges, vec2(132.0 + row, mod(floor(column), count)), grain_data, false);
}

Surface blend_surface(Surface a, Surface b, float weight) {
	Surface result;
	result.color = mix(a.color, b.color, weight);
	result.height = mix(a.height, b.height, weight);
	result.roughness = mix(a.roughness, b.roughness, weight);
	return result;
}

vec2 mirrored_tile(vec2 uv) {
	return 1.0 - abs(fract(uv * 0.5) * 2.0 - 1.0);
}

Surface floodplain(vec2 p, vec2 grain_data) {
	float runnels = mottling((p + vec2(mottling(p * 0.21), mottling(p.yx * 0.17)) * 1.24) * vec2(0.26, 0.48));
	float sediment = mottling(p * vec2(1.34, 3.12));
	vec2 soil_tile = p / 5.75 + vec2(0.17, 0.41);
	vec2 soil_uv = mirrored_tile(soil_tile);
	vec2 soil_uv2 = mirrored_tile(vec2(p.x * 0.59 + p.y * 0.81, p.y * 0.59 - p.x * 0.81) / 8.3 + vec2(0.29, 0.07));
	float soil_edge = min(min(soil_uv.x, 1.0 - soil_uv.x), min(soil_uv.y, 1.0 - soil_uv.y));
	float soil_blend = 1.0 - smoothstep(0.00, 0.19, soil_edge) * mix(0.38, 0.84, sediment);
	vec3 earth = mix(texture(floodplain_silt, soil_uv, -0.55).rgb, texture(floodplain_silt, soil_uv2, -0.55).rgb, soil_blend);
	float basin = smoothstep(0.43, 0.75, runnels * 0.72 + sediment * 0.28);
	earth *= mix(vec3(0.98, 0.96, 0.93), vec3(0.76, 0.80, 0.83), basin);

	float flow = 50.25 + sin((p.x - 19.0) * 0.145) * 1.82 + sin(p.x * 0.051) * 1.39;
	float drift = (mottling(p * 0.52) - 0.5) * 1.72;
	float broken_edge = abs(p.y - flow + drift) + sediment * 0.48 - 0.20;
	float path = 1.0 - smoothstep(0.62, 1.88, broken_edge);
	float remnants = smoothstep(0.35, 0.67, mottling(p * 0.47) * 0.53 + sediment * 0.30 + grain_data.x * 0.17);
	vec2 slate_tile = vec2(p.x * 0.88 - p.y * 0.47, p.x * 0.47 + p.y * 0.88) / 4.81;
	vec2 slate_uv = fract(slate_tile);
	float slate_edge = min(min(slate_uv.x, 1.0 - slate_uv.x), min(slate_uv.y, 1.0 - slate_uv.y));
	float orientation = floor(grain(floor(slate_tile)) * 4.0) * 1.5707963;
	float sine = sin(orientation);
	float cosine = cos(orientation);
	vec2 stone_uv = mat2(vec2(cosine, sine), vec2(-sine, cosine)) * (slate_uv - 0.5) + 0.5;
	vec3 stone = texture(floodplain_stone, stone_uv, -0.55).rgb * vec3(0.98, 0.98, 1.01);
	float exposure = path * (0.34 + 0.66 * remnants) * (1.0 - basin * 0.38);
	float loose = smoothstep(0.57, 0.83, sediment * 0.50 + grain_data.x * 0.17 + runnels * 0.33);
	float old_course = 1.0 - smoothstep(1.85, 3.18, broken_edge);
	exposure = max(exposure, loose * old_course * 0.37) * smoothstep(0.0, 0.09 + sediment * 0.06, slate_edge);
	float lowland = dot(earth, vec3(0.30, 0.46, 0.24));
	float slab = dot(stone, vec3(0.29, 0.46, 0.25));
	Surface result;
	vec2 bed = (p - vec2(35.0, 56.2)) * vec2(0.77, 1.0);
	float furrows = length(bed) + sin(p.x * 0.62 + p.y * 0.49) + 0.66 * sediment;
	float silt_wave = sin(furrows * 11.6 + 2.13 * sin(furrows * 3.3) + grain_data.x);
	float trough = (1.0 - smoothstep(5.3, 13.6, length(bed))) * (0.32 + basin * 0.68);
	earth *= 1.0 - trough * (0.33 + 0.13 * silt_wave);
	float depth = runnels * 0.54 + sediment * 0.10 + mottling(p * 1.06) * 0.13 + grain_data.x * 0.052;
	depth += 0.20 * (1.0 - smoothstep(0.1, 1.0, length((p - vec2(31.55,57.22)) * vec2(0.30,0.64))));
	depth -= 0.516 + 0.19 * smoothstep(9.0, 18.0, length(bed)) + exposure * 0.11;
	float water = smoothstep(-0.006, 0.006, depth);
	float mud = smoothstep(-0.085, 0.012, depth + 0.018 * (grain_data.y-0.5));
	result.color = mix(earth, stone, exposure) * (1.0 - mud * 0.41) * (0.86 + grain_data.y * 0.28);
	result.height = lowland * 0.024 + sediment * 0.002 + (slab - lowland) * exposure * 0.043 + grain_data.y * 0.003;
	result.roughness = mix(0.94 - basin * 0.43, 0.78 + sediment * 0.12, exposure) - mud * 0.12;
	if (depth > -0.006) {
		vec2 wind = p * vec2(2.6, 9.0) + vec2(0.0, sin(p.x*3.1)*0.43);
		float waves = mottling(wind + vec2(TIME * 0.21, TIME * 0.58)) - 0.5;
		vec2 tile = floor(p / 2.45);
		float seed = grain(tile);
		vec2 local = (fract(p / 2.45) - 0.5) * 2.45 - vec2(seed-0.5, grain(tile+17.0)-0.5);
		float t = fract(TIME * 0.32 + seed);
		float radius = length(local);
		float ring = radius - 0.70 * t;
		float ripple = sin(ring * 86.0) * (1.0 - smoothstep(0.01,0.13,abs(ring))) * smoothstep(0.0,0.11,t) * (1.0 - smoothstep(0.15,0.74,t));
		vec2 wake = p - footstep;
		float wake_r = length(wake) - 0.97 * step_age;
		float foot = sin(wake_r * 57.0) * (1.0 - smoothstep(0.01,0.17,abs(wake_r))) * (1.0 - smoothstep(0.16,0.99,step_age));
		ripple = ripple * 0.60 + foot;
		vec2 q = p + local / max(radius,0.01) * ripple * 0.06 + vec2(waves * 0.047, waves * 0.18);
		float cloud = mottling(q * 0.61) * 0.36 + mottling(q * 0.21) * 0.64;
		float branch = mottling(q * vec2(2.4,0.62) + vec2(sin(q.y*1.6)*0.46,0.0));
		float shade = branch * 0.39 + mottling(q * 4.7) * 0.16 + 0.32 * cloud + 0.13 * mottling(q * 13.0);
		float opening = smoothstep(0.406,0.548,shade);
		vec3 sky = mix(vec3(0.20,0.26,0.255),vec3(0.44,0.53,0.56),opening * (0.50 + cloud * 0.64));
		vec3 bottom = mix(result.color, vec3(0.177,0.207,0.184), smoothstep(0.0,0.135,depth));
		float reflection = clamp(0.43 + 0.34 * cloud + waves * 0.17 + ripple * 0.21,0.1,0.86);
		float light = smoothstep(0.24,0.49,waves) * opening * 0.075 + max(0.0,ripple) * 0.13;
		result.color = mix(result.color, mix(bottom,sky,reflection) + light, water);
		result.height = mix(result.height,0.006 + waves * 0.001 + ripple * 0.0007,water);
		result.roughness = mix(result.roughness, 0.26, water);
	}
	return result;
}

Surface old_timber(vec2 p, vec2 grain_data) {
	float row = floor(p.y / 0.29);
	float across = fract(p.y / 0.29);
	float along = p.x / 2.21 + grain(vec2(row, 9.0)) * 0.94;
	float seam = min(min(across, 1.0 - across) * 0.29, min(fract(along), 1.0 - fract(along)) * 2.21);
	float board = smoothstep(0.004, 0.026, seam);
	float fiber = mottling(p * vec2(2.1, 38.0) + vec2(grain_data.x * 2.2, 0.0));
	float split = sin(p.y * 104.0 + grain_data.x * 5.0 + fiber * 1.8) * 0.5 + 0.5;
	float age = grain(vec2(floor(along), row)) * 0.76 + grain_data.x * 0.24;
	vec3 oak = mix(silt_tint.rgb * 0.69, stone_tint.rgb * 1.22, age * 0.53 + fiber * 0.22);
	oak *= (0.72 + fiber * 0.32 + split * 0.15);
	float metal = 1.0 - smoothstep(0.016, 0.032, length(vec2((fract(along + 0.5) - 0.5) * 2.21 - 0.075, (abs(across - 0.5) - 0.23) * 0.29)));
	Surface result;
	result.color = mix(oak * 0.37, oak, board);
	result.color = mix(result.color, slate_tint.rgb * 0.51, metal * board);
	result.height = (0.012 + fiber * 0.004) * board;
	result.roughness = 0.91 - age * 0.19;
	return result;
}

float gauge(vec2 local, float radius) {
	vec2 q = local / radius;
	float r = length(q);
	float angle = atan(q.y, q.x + 0.00001);
	float spoke = abs(fract(angle * 7.63944 + 0.5) - 0.5);
	float scale = max(abs(r - 0.879) - 0.036, (spoke - 0.09) * 0.13);
	float border = min(abs(r - 0.93), abs(r - 0.82)) - 0.005;
	float petals = abs(r - 0.54 - 0.20 * cos(angle * 8.0)) - 0.009;
	float iris = min(abs(r - 0.21), abs(r - 0.15)) - 0.008;
	return 1.0 - smoothstep(0.0, 0.027, min(min(border, scale), min(petals, iris)) * radius);
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	top_face = (MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	vec2 p = world_point.xz;
	vec2 grain_data = vec2(mottling(p * 4.7), mottling(p * 26.0 + vec2(16.0, 41.0)));
	Surface ground;
	if (surface_kind == 3) {
		ground = old_timber(p, grain_data);
	} else if (surface_kind == 4) {
		ground = flagstones(p, vec2(0.84, 0.66), grain_data, true);
		float frame = box_distance(p - vec2(112.0, 42.0), vec2(12.05, 19.85), 1.35);
		float inlay = 1.0 - smoothstep(0.021, 0.058, min(abs(frame), abs(frame + 0.28)));
		inlay *= (0.20 + grain_data.x * 0.36 + mottling(p * 0.95) * 0.25) * (0.78 + grain_data.y * 0.22);
		ground.color = mix(ground.color, bronze_tint.rgb, inlay);
		ground.roughness = mix(ground.roughness, 0.62, inlay);
		vec2 local = p - vec2(112.0, 42.0);
		float wheel = length(local);
		if (wheel < 7.2) {
			float patina = smoothstep(0.2, 0.8, grain_data.x);
			float seal = gauge(local, 7.1) * (0.36 + patina * 0.64);
			vec3 copper = mix(vec3(0.085, 0.24, 0.19), vec3(0.59, 0.35, 0.10), patina);
			ground.color *= mix(vec3(0.69, 0.80, 0.85), vec3(1.0), smoothstep(5.6, 7.15, wheel + grain_data.x * 0.26));
			ground.color = mix(ground.color, copper, seal);
			ground.height += seal * 0.002;
			ground.roughness = mix(ground.roughness, 0.44, seal);
		}
		float channel = abs(mod(local.x + 4.3, 8.6) - 4.3);
		float waterline = 1.0 - smoothstep(0.28, 1.18, channel + grain_data.x * 0.38);
		ground.color *= mix(vec3(1.0), vec3(0.46, 0.68, 0.66), waterline);
		ground.roughness *= 1.0 - waterline * 0.44;
	} else {
		vec2 district = texture(ground_mask, p / map_size).rg;
		float erosion = mottling(p * 0.84) * 0.63 + mottling(p * 3.4) * 0.37;
		float spread = district.r + (erosion - 0.5) * 0.69;
		float earth = smoothstep(0.15, 0.85, spread);
		ground = flagstones(p, vec2(0.56, 0.41), grain_data, false);
		vec2 bell_court = vec2(41.8, 12.4);
		vec2 pump_court = vec2(79.0, 37.5);
		vec2 entry_court = vec2(9.92, 40.1);
		vec2 court = p.x < 23.0 ? entry_court : (p.x < 61.0 ? bell_court : pump_court);
		float radius = length(p - court);
		float limit = p.x < 23.0 ? 3.2 : (p.x < 61.0 ? 5.08 : 6.4);
		if (radius < limit) {
			Surface circle = ring_paving(p, court, radius, grain_data);
			float worn_edge = 1.0 - smoothstep(limit - 0.61, limit, radius + (grain_data.x - 0.5) * 0.27);
			ground = blend_surface(ground, circle, worn_edge);
			float seal = gauge(p - court, limit * 0.88) * (0.39 + grain_data.x * 0.49);
			ground.color = mix(ground.color, vec3(0.48, 0.27, 0.083), seal);
			ground.height += seal * 0.008;
		}
		if (earth > 0.001) {
			ground = blend_surface(ground, floodplain(p, grain_data), earth);
		}
		float damp = smoothstep(0.52, 0.78, erosion * 0.51 + mottling(p * 0.21) * 0.49 + district.g * 0.19);
		ground.color *= mix(vec3(1.0), vec3(0.42, 0.64, 0.66), damp * (1.0 - earth * 0.64));
		ground.roughness *= 1.0 - damp * 0.48;
		ground.color *= 1.0 - district.g * 0.15;
	}

	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	float dhx = dFdx(ground.height);
	float dhy = dFdy(ground.height);
	float area = dx.x * dy.y - dx.y * dy.x;
	if (top_face > 0.9 && abs(area) > 0.0000001) {
		vec2 slope = vec2(dhx * dy.y - dx.y * dhy, dx.x * dhy - dhx * dy.x) / area;
		slope = clamp(slope, vec2(-0.49), vec2(0.49));
		NORMAL = normalize((VIEW_MATRIX * vec4(-slope.x, 1.0, -slope.y, 0.0)).xyz);
	}
	float age = mottling(p * 0.34) * 0.63 + grain_data.x * 0.37;
	float shade = 0.78 + age * 0.27;
	float damp = smoothstep(0.36, 0.72, age + 0.075 * sin(p.x - p.y * 0.37));
	float ink = smoothstep(0.18, 0.83, mottling(p * 0.16 + grain_data.xx * 0.11));
	vec3 glaze = mix(vec3(0.62, 0.86, 0.95), vec3(1.04, 0.98, 0.91), ink);
	ground.roughness *= 1.0 - damp * (1.0 - ink) * 0.45;
	vec3 paving_tint = ground.color * glaze * shade * mix(1.0, 0.82, damp);
	float trough = mottling(p * vec2(0.51, 0.92) + grain_data.x * 0.17);
	float slick = smoothstep(0.61, 0.81, trough * 0.57 + age * 0.31 + grain_data.x * 0.18 + damp * 0.075) * top_face;
	float refraction = sin(p.y * 19.0 + grain_data.x * 8.0 + TIME * 1.51) * 0.038;
	float gleam = smoothstep(0.42, 0.86, mottling(p * vec2(0.78, 3.68) + refraction + vec2(0.0, TIME * 0.14)));
	vec3 sky = mix(vec3(0.061, 0.115, 0.122), vec3(0.27, 0.43, 0.50), gleam);
	ALBEDO = mix(paving_tint, paving_tint * 0.59 + sky * 0.46, slick * 0.72);
	ground.roughness = mix(ground.roughness, 0.24, slick);
	EMISSION = vec3(0.025, 0.042, 0.057) * gleam * slick;
	ROUGHNESS = ground.roughness;
}
