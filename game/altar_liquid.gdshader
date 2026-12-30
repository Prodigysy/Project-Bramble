shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform float flow_time = 0.0;
varying vec2 liquid_position;

void vertex() {
	liquid_position = VERTEX.xz;
}

float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), f.x), f.y);
}

float eddy(vec2 p) {
	mat2 turn = mat2(vec2(1.64, 1.23), vec2(-1.23, 1.64));
	float sum = 0.58 * noise(p);
	p = turn * p + 1.891;
	sum += 0.28 * noise(p);
	return sum + 0.14 * noise(turn * p);
}

float flecks(vec2 p, float t) {
	vec2 cell = floor(p);
	float n = hash(cell);
	vec2 offset = vec2(n, hash(cell + 19.31));
	vec2 shift = fract(p) - 0.5 + (offset - 0.5) * 0.74;
	float size = mix(0.038, 0.104, offset.y);
	float blur = min(0.18, 0.57 * length(fwidth(p)));
	float core = 1.0 - smoothstep(0.0, size + blur, length(shift));
	float pulse = 0.49 + 0.51 * cos(n * 24.7 + t * (2.12 + offset.y));
	return core * pulse * smoothstep(0.43, 0.74, offset.y) * size / max(size, blur);
}

void fragment() {
	vec2 p = liquid_position;
	float r = length(p);
	float t = flow_time;
	float bend = 0.69 * (1.0 - r * r) + 0.29 * sin(1.32 * r + 0.71 * t);
	vec2 q = mat2(vec2(cos(bend), sin(bend)), vec2(-sin(bend), cos(bend))) * p;
	vec2 drift = vec2(t * 0.087, -t * 0.063);
	vec2 warp = vec2(eddy(q * 1.9 + drift), eddy(q * 2.1 - drift.yx + 4.7)) - 0.5;
	vec2 marble = q * 1.86 + warp * 1.83;
	float height = eddy(marble + drift.yx);
	float veins = eddy(marble * 1.96 - drift);
	float light = smoothstep(0.19, 0.87, height * 0.72 + veins * 0.28 + charge * 0.13);
	float d = abs(height + 0.165 * (veins - 0.5) - 0.522);
	float line = 1.0 - smoothstep(0.0, 0.041 + fwidth(d) * 0.24, d);
	vec3 wine = vec3(0.123, 0.039, 0.060);
	vec3 copper = vec3(0.715, 0.223, 0.061);
	vec3 honey = vec3(1.0, 0.65, 0.175);
	vec3 sap = mix(wine, copper, smoothstep(0.0, 0.77, light));
	sap = mix(sap, honey, smoothstep(0.51, 1.0, light));
	sap += vec3(0.43, 0.251, 0.060) * line * (0.32 + veins);
	sap *= 0.78 + 0.22 * charge;
	float edge = smoothstep(0.70, 1.0, r);
	sap = mix(sap, vec3(0.115, 0.043, 0.038), edge * 0.77);
	vec2 wave = p + warp * 0.18 + (veins - 0.5) * 0.081;
	vec2 sky = vec2(wave.x, wave.y - wave.x * 0.28);
	float glint = exp(-24.0 * dot(sky + vec2(0.36, 0.41), sky + vec2(0.36, 0.41)));
	float arc = length(wave + vec2(0.22, 0.058));
	float streak = 1.0 - smoothstep(0.0, 0.091, abs(arc - 0.52));
	float foil = (streak + 0.22) * glint;
	float film = 1.0 - smoothstep(0.003, 0.037, abs(r - 0.95 - 0.01 * warp.x));
	float reflection = max(0.0, dot(p, vec2(-0.49, -0.85)));
	float edge_light = film * (0.086 + reflection * 0.79 + 0.21 * veins);
	float gold = flecks(q * 7.84 + warp * 0.86 + drift, t);
	sap += vec3(1.0, 0.91, 0.71) * (foil + edge_light + gold * 1.61);
	sap += vec3(0.4, 0.30, 0.15) * (1.0 - smoothstep(0.01, 0.25, abs(sky.y - 0.34))) * (0.23 + warp.y);
	ALBEDO = OUTPUT_IS_SRGB ? sap : pow(max(sap, vec3(0.0)), vec3(2.2));
}
