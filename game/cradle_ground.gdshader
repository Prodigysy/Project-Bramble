shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec2 origin;
uniform float radius = 1.0;
uniform int room = 0;
varying vec2 world;

float line(float d, float width) {
	return 1.0 - smoothstep(width, width + 0.018, abs(d));
}

float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.103, 0.113, 0.137));
	v += dot(v, v.yzx + 33.3);
	return fract((v.x + v.y) * v.z);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = world - origin;
	float r = length(p);
	float angle = atan(p.y, p.x + 0.0001);
	float cloud = texture(grain, world * 0.111).r;
	float fleck = texture(grain, world * 0.655).r;
	float grainy = texture(grain, world * 2.4).r;
	float stone = texture(grain, world * 0.285 + 11.0).r;
	vec2 warp = vec2(fleck, grainy) - 0.5;
	vec2 xy = p + warp * 0.054 + 0.072 * (stone - 0.5);
	bool bridge = room < 0;
	bool heart = room == 5;
	bool organic = (room == 2 || room == 0 || heart);
	float ring = length(xy) / 0.82;
	float blocks = max(6.0, floor((floor(ring) + 0.6) * 3.5));
	vec2 tile = vec2(ring, (atan(xy.y, xy.x + 0.0001) / TAU + 0.5) * blocks + fract(floor(ring) * 0.38));
	if (bridge) {
		tile = (room == -2 ? xy.yx : xy) / vec2(1.12, 0.56);
		tile.x += mod(floor(tile.y), 2.0) * 0.5;
	}
	float variance = hash(floor(tile));
	vec2 seam = min(fract(tile), 1.0 - fract(tile));
	float edge = min(seam.x, seam.y * (bridge ? 0.56 : 1.6));
	float grout = smoothstep(0.006, 0.042, edge + (grainy - 0.5) * 0.045);
	float bevel = smoothstep(0.015, 0.085, edge);
	float weathering = smoothstep(0.30, 0.79, 0.62 * cloud + fleck * 0.38);
	vec3 slate = mix(vec3(0.30,0.28,0.28), vec3(0.34,0.38,0.38), stone);
	if (room == 2) { slate *= vec3(0.88, 1.08, 0.96); }
	if (room == 3) { slate *= vec3(1.15, 0.98, 0.86); }
	if (heart) { slate *= vec3(1.12, 0.86, 0.92); }
	vec3 albedo = slate * (0.53 + cloud * 0.35 + fleck * 0.28 + grainy * 0.19 + variance * 0.28);
	albedo = mix(albedo, vec3(0.13,0.18,0.15) * (1.0 + grainy), weathering * 0.45);
	albedo *= 0.50 + grout * 0.35 + 0.15 * bevel;
	float inlay = 0.0;
	float life = 0.0;
	if (!bridge) {
		float d = r / radius;
		float winding = sin(angle * 10.0 + PI * 0.5);
		float w = (fleck - 0.5) * 0.028;
		inlay = line(r - radius * 0.36, 0.025) + line(r - radius * 0.40, 0.012);
		inlay += line(r - radius * 0.38 + winding * radius * 0.02 + w, 0.012);
		inlay += line(r - radius + 0.44, 0.022) + line(r - radius + 0.60, 0.012);
		inlay += line(r - radius * 0.19 - sin(angle * 5.0) * radius * 0.16 + w, 0.021);
		inlay *= smoothstep(0.16, 0.51, cloud * 0.62 + grainy * 0.38);
		albedo *= 1.0 - smoothstep(0.7, 1.02, d) * 0.28;
		float veins = sin(angle * 9.0 + p.x * 0.32 + sin(r * 2.1 + angle * 5.0) * 0.53 + (stone - 0.5) * 1.2);
		float capillary = abs(veins) * max(1.0, r);
		float pulse = 0.57 + 0.43 * sin(r * 2.0 + TIME * 3.0 - angle * 2.0);
		float mask = smoothstep(organic ? 0.4 : 0.74, 0.94, d + (cloud - 0.5) * 0.6);
		albedo = mix(albedo, vec3(0.19, 0.107, 0.11) * (0.75 + grainy), mask * (1.0 - smoothstep(0.08, 0.6, capillary)));
		life = mask * (1.0 - smoothstep(0.0, 0.088, capillary)) * pulse;
	} else {
		float side = room == -2 ? abs(p.y) : abs(p.x);
		inlay = line(side - radius + 0.38, 0.025) + line(side - radius + 0.26, 0.014);
		albedo *= 1.0 - smoothstep(radius - 0.7, radius, side) * 0.37;
	}
	inlay = clamp(inlay, 0.0, 0.9);
	albedo = mix(albedo, vec3(0.71,0.50,0.25) * (0.53 + stone), inlay);
	float height = (bevel * 0.028 + fleck * 0.037 + grainy * 0.013 + inlay * 0.005);
	vec3 dp1 = dFdx(VERTEX);
	vec3 dp2 = dFdy(VERTEX);
	vec3 x = cross(dp2, NORMAL);
	vec3 y = cross(NORMAL, dp1);
	float det = dot(dp1,x);
	vec3 grad = sign(det) * (x * dFdx(height) + y * dFdy(height));
	NORMAL = normalize(max(abs(det), 0.0000001) * NORMAL - grad);
	ALBEDO = OUTPUT_IS_SRGB ? albedo : pow(albedo, vec3(2.2));
	ROUGHNESS = clamp(0.84 - weathering * 0.29 - inlay * 0.34, 0.28, 0.9);
	METALLIC = inlay * 0.54;
	EMISSION = vec3(0.72, 0.045, 0.008) * life;
}
