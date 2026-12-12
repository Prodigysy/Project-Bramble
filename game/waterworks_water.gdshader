shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D shore_depth : filter_linear, repeat_disable;
uniform vec2 shore_origin = vec2(-8.0);
uniform vec2 shore_size = vec2(144.0, 94.0);
uniform float shore_range = 6.0;
uniform bool narrow_channel = false;
uniform vec2 shoal_center = vec2(65.48, 63.15);
uniform float shoal_strength = 0.0;
uniform float ferry_angle = 0.11;
uniform vec4 deep_water : source_color = vec4(0.061, 0.164, 0.183, 1.0);
uniform vec4 shoal_water : source_color = vec4(0.177, 0.332, 0.290, 1.0);
uniform vec4 pool_water : source_color = vec4(0.174, 0.417, 0.380, 1.0);
uniform vec4 moonlight : source_color = vec4(0.556, 0.738, 0.714, 1.0);
uniform vec4 foam_color : source_color = vec4(0.482, 0.646, 0.547, 1.0);
uniform vec4 lantern_light : source_color = vec4(0.981, 0.628, 0.330, 1.0);
varying vec3 world_point;

float grain(vec2 p) {
	vec3 value = fract(vec3(p.xyx) * 0.1031);
	value += dot(value, value.yzx + 33.33);
	return fract((value.x + value.y) * value.z);
}

float noise(vec2 p) {
	vec2 tile = floor(p);
	vec2 cell = fract(p);
	vec2 f = cell * cell * (3.0 - 2.0 * cell);
	return mix(
		mix(grain(tile), grain(tile + vec2(1.0, 0.0)), f.x),
		mix(grain(tile + vec2(0.0, 1.0)), grain(tile + vec2(1.0, 1.0)), f.x), f.y
	);
}

float lantern(vec2 p, vec2 at, float radius) {
	vec2 offset = (p - at) * vec2(1.25, 0.70);
	return 1.0 - smoothstep(0.15, radius, length(offset));
}

float eel_pool(vec2 p, float center_x) {
	vec2 offset = (p - vec2(center_x, 64.0)) / vec2(3.90, 5.60);
	return 1.0 - smoothstep(0.16, 1.13, dot(offset, offset));
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_point.xz;
	float t = TIME;
	float shore = texture(shore_depth, (p - shore_origin) / shore_size).r * shore_range;
	float pool = max(eel_pool(p, 68.05), max(eel_pool(p, 75.95), eel_pool(p, 83.85)));
	float shallow = 1.0 - smoothstep(0.40, 4.65, shore);
	float depth_grain = noise(p * 0.30);
	vec2 drift = p + vec2(-0.74, -0.32) * t;
	float bend = noise(p * 0.78 - vec2(t * 0.23, -t * 0.15));
	float swell = dot(drift, vec2(1.76, 0.93)) + bend * 1.9;
	float midwave = dot(drift, vec2(-2.75, 2.14)) + sin(swell) * 0.67;
	float capillary = dot(drift, vec2(6.86, 5.12)) + sin(midwave) * 0.81 + t * 1.13;
	vec2 slope = vec2(0.13, 0.045) * cos(swell)
		+ vec2(-0.083, 0.091) * cos(midwave)
		+ vec2(0.060, 0.032) * cos(capillary);
	vec3 surface_normal = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 halfway = normalize(normalize(vec3(-0.13, 0.82, -0.56)) + eye);
	float shine = pow(max(dot(surface_normal, halfway), 0.0), 43.0);
	float reflection = pow(1.0 - clamp(dot(surface_normal, eye), 0.0, 1.0), 2.65);
	vec3 color = mix(deep_water.rgb, shoal_water.rgb, shallow * (0.76 + 0.21 * depth_grain));
	color = mix(color, pool_water.rgb, pool * (0.10 + 0.36 * shallow));
	color *= 0.81 + depth_grain * 0.24 + cos(swell) * 0.063;
	vec2 bottom = p * 3.82 + slope * 2.3;
	float sediment = noise(bottom);
	float ripple_on_bed = 1.0 - smoothstep(0.045, 0.19, abs(sin(bottom.x + sin(bottom.y * 1.13)) + sin(bottom.y * 0.83 - t * 0.46)));
	color += moonlight.rgb * (sediment * 0.022 + ripple_on_bed * 0.055 * sediment) * shallow * shallow;
	float crest = smoothstep(0.89, 0.997, cos(capillary + sin(swell) * 0.58));
	float crest_breaks = smoothstep(0.44, 0.84, noise(drift * vec2(1.0, 0.54)));
	color += moonlight.rgb * (reflection * 0.17 + shine * (0.038 + bend * 0.086) + crest * crest_breaks * 0.106);

	if (narrow_channel) {
		float corridor = 1.0 - smoothstep(0.22, 0.47, abs(UV.x - 0.5));
		float turbulence = noise(p * vec2(10.0, 2.3) - vec2(0.0, t * 2.7));
		float running = smoothstep(0.34, 0.88, sin(p.y * 10.3 - t * 5.4 + turbulence * 3.3) * 0.54 + turbulence * 0.46);
		color = mix(deep_water.rgb * 0.80, shoal_water.rgb, corridor * 0.77);
		color += moonlight.rgb * (running * 0.082 + shine * 0.06) * corridor;
	} else {
		float shore_phase = dot(p, vec2(1.4, -1.65)) - t * 1.9 + bend * 5.9;
		float wash = 0.74 + sin(shore_phase) * 0.071;
		float lapping = 1.0 - smoothstep(0.028, 0.115, abs(shore - wash));
		float backwash = 1.0 - smoothstep(0.015, 0.090, abs(shore - wash - 0.25));
		float breaks = smoothstep(0.29, 0.73, noise(p * 1.52 - vec2(t * 0.27, t * 0.11)));
		color = mix(color, foam_color.rgb, (lapping * 0.40 + backwash * 0.13) * breaks);
		float warm = max(lantern(p, vec2(6.60, 36.30), 4.8), lantern(p, vec2(11.25, 36.30), 4.5));
		warm = max(warm, max(lantern(p, vec2(87.95, 46.74), 4.5), lantern(p, vec2(100.15, 46.74), 4.5)));
		warm = max(warm, max(lantern(p, vec2(80.0, 15.14), 3.7), lantern(p, vec2(86.05, 15.25), 3.7)));
		float streak = smoothstep(0.56, 0.96, 0.55 + cos(midwave * 1.47) * 0.31 + cos(capillary) * 0.13);
		color += lantern_light.rgb * warm * warm * streak * 0.26;
		if (p.x > 64.0 && p.x < 88.0 && p.y > 58.0 && p.y < 70.0) {
			vec2 local = vec2(mod(p.x - 64.0, 8.0) - 4.0, (p.y - 64.0) * 0.68);
			float radius = length(local);
			float curl = atan(local.y, local.x + 0.001) * 5.0 + radius * 10.0 - t * 1.15;
			float eddy = smoothstep(0.49, 0.99, sin(curl + bend * 6.4 + 1.65 * noise(p * 1.71))) * smoothstep(0.3, 0.88, noise(p * 2.57));
			float pool = (1.0 - smoothstep(2.35, 4.05, radius)) * smoothstep(0.04, 0.9, shore);
			color += pool * (vec3(0.0, 0.083, 0.035) + vec3(0.22, 0.34, 0.24) * eddy);
		}
		float shoal = length((p - shoal_center) * vec2(0.76, 1.20));
		float wake = 1.0 - smoothstep(0.031, 0.115, abs(fract(shoal * 1.65 - t * 1.35 + bend * 0.25) - 0.5));
		color += moonlight.rgb * shoal_strength * wake * (1.0 - smoothstep(0.26, 1.52, shoal)) * 0.19;
		vec2 pier = p - vec2(95.0, 44.0);
		float c = cos(ferry_angle);
		float s = sin(ferry_angle);
		vec2 hull = mat2(vec2(c, s), vec2(-s, c)) * pier;
		float bow = abs(hull.y) - 3.82 + hull.x * hull.x * 0.037;
		float approach = smoothstep(0.08, 0.32, bow) * (1.0 - smoothstep(0.56, 1.18, bow));
		float wash_hull = (1.0 - smoothstep(3.2, 5.29, abs(hull.x))) * approach * crest_breaks;
		color = mix(color, foam_color.rgb, wash_hull * (0.17 + 0.27 * crest));
	}
	ALBEDO = color;
}
