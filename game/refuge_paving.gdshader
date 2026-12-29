shader_type spatial;

uniform vec4 tone : source_color = vec4(0.32, 0.29, 0.25, 1.0);
uniform sampler2D occlusion : filter_linear, repeat_disable;
uniform bool timber = false;
uniform bool textured_timber = false;
uniform sampler2D surface_detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_point;

float grain(vec2 p) {
	vec3 value = fract(vec3(p.xyx) * 0.1031);
	value += dot(value, value.yzx + 33.33);
	return fract((value.x + value.y) * value.z);
}

float noise_at(vec2 p) {
	vec2 i = floor(p);
	vec2 w = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(grain(i), grain(i + vec2(1, 0)), w.x),
		mix(grain(i + vec2(0, 1)), grain(i + vec2(1)), w.x), w.y);
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float line(float at, float width, float feather) {
	return 1.0 - smoothstep(width, width + feather, abs(at));
}

vec3 gallery_inlay(vec2 p, vec3 stone, float grain_light, float weather) {
	vec2 q = (p - vec2(15.10, 10.96)) / vec2(1.0, 0.91);
	float radius = length(q);
	float feather = clamp(fwidth(radius) * 0.69, 0.009, 0.039);
	if (radius > 7.65) {
		return stone;
	}
	vec2 a = abs(q);
	float angle = atan(q.y, q.x + 0.00001);
	float border = radius - 5.57 * (1.0 - 0.225 * cos(4.0 * angle));
	float edging = max(line(border - 0.058, 0.016, feather), line(border + 0.058, 0.016, feather));
	float inset = line(border, 0.055, feather);
	float star = pow(a.x / 2.71, 0.61) + pow(a.y / 2.42, 0.61);
	float fillet = line(star - 1.0, 0.006, feather * 0.44);
	float inner = line(star - 0.82, 0.006, feather * 0.45);
	float axis = min(a.x, a.y);
	float spine = line(axis, 0.017, feather) * (1.0 - smoothstep(0.94, 1.0, star));
	float leaf_y = clamp((q.y + 2.13) / 2.13, 0.0, 1.0);
	float leaf_x = sin(leaf_y * 3.14159265) * (0.25 + 0.54 * leaf_y);
	float petal = line(a.x - leaf_x, 0.026, feather) * step(0.008, leaf_x);
	float crest = max(petal, line(a.x - leaf_x * 0.55, 0.021, feather) * step(0.01, leaf_x));
	float gold = max(max(edging * 0.68, fillet), max(inner, max(spine, crest)));
	float patina = 0.56 + 0.23 * weather + grain_light * 0.17;
	float halo = line(radius - 3.04, 0.027, feather) + line(radius - 3.18, 0.014, feather);
	float sector = mod(angle + 0.261799, 0.523599) - 0.261799;
	vec2 spoke = radius * vec2(cos(sector), abs(sin(sector)));
	float tile_arc = sin(clamp((spoke.x - 1.08) / 1.89, 0.0, 1.0) * 3.141593);
	float vase = spoke.y - tile_arc * 0.431;
	float flower = line(vase, 0.022, feather) * step(0.02, tile_arc);
	float facet = (1.0 - smoothstep(-0.02, 0.02, vase)) * step(0.02, tile_arc);
	float bead = length(spoke - vec2(3.12, 0.0));
	float pendant = line(bead - 0.119, 0.028, feather);
	float comb = step(0.3, cos(angle * 96.0)) * line(radius - 3.11, 0.056, feather);
	float tracery = max(max(halo, pendant), max(flower, 0.35 * comb));
	gold = max(gold, tracery * smoothstep(0.82, 1.01, star));
	stone *= 1.0 - 0.305 * (1.0 - smoothstep(2.94, 3.24, radius));
	vec3 glaze = mix(vec3(0.079, 0.197, 0.194), vec3(0.18, 0.385, 0.33), 0.5 + 0.5 * sin(angle * 12.0));
	stone = mix(stone, glaze, facet * 0.61);
	stone = mix(stone, vec3(0.90, 0.54, 0.23), (1.0 - smoothstep(0.045, 0.088, bead)) * 0.81);
	vec3 enamel = mix(vec3(0.18, 0.32, 0.29), vec3(0.47, 0.31, 0.18), inset);
	vec3 result = mix(stone, enamel, (1.0 - smoothstep(0.8, 0.98, star)) * 0.54 + inset * 0.67);
	return mix(result, vec3(0.74, 0.52, 0.30), gold * patina);
}

void fragment() {
	vec2 p = world_point.xz;
	float weather = noise_at(p * 0.61);
	float erosion = noise_at(p * 8.3);
	float relief;
	if (timber) {
		float fibers = noise_at(p * vec2(2.4, 41.0) + weather);
		vec3 wood = tone.rgb * (0.83 + fibers * 0.29);
		if (textured_timber) {
			wood = texture(surface_detail, p / vec2(6.6, 4.72)).rgb * vec3(1.07, 0.96, 0.89);
		}
		ALBEDO = wood * (0.84 + weather * 0.22);
		relief = dot(wood, vec3(0.299, 0.587, 0.114)) * 0.042;
		ROUGHNESS = 0.58 + weather * 0.30;
	} else {
		vec2 tile = p / 3.18;
		vec2 uv = abs(fract(tile * 0.5) * 2.0 - 1.0);
		vec3 rock = texture(surface_detail, uv).rgb;
		float damp = smoothstep(0.52, 0.81, weather * 0.72 + erosion * 0.28);
		float height = dot(rock, vec3(0.299, 0.587, 0.114));
		vec3 stone = mix(rock * vec3(1.11, 0.98, 0.88), tone.rgb, 0.36);
		stone *= 0.86 + smoothstep(0.11, 0.51, height) * 0.28;
		stone *= mix(vec3(1.0), vec3(0.71, 0.78, 0.73), damp * 0.85);
		vec2 sill = abs(p - vec2(3.2, 19.86));
		float bevel = abs(sill.x + sill.y * 0.64 - 0.20);
		float brass = max(line(bevel, 0.027, 0.018), line(sill.x, 0.035, 0.016) * step(0.30, sill.y));
		brass *= step(18.52, p.y) * (1.0 - smoothstep(21.86, 22.05, p.y));
		ALBEDO = mix(gallery_inlay(p, stone, height, weather), vec3(0.84, 0.60, 0.32), brass * 0.78);
		relief = height * 0.029 + erosion * 0.003;
		ROUGHNESS = 0.86 - 0.32 * damp;
	}
	float contact = texture(occlusion, p / vec2(32.0, 24.0)).r;
	ALBEDO *= 1.0 - 0.43 * contact;
	vec2 glass = vec2(p.x - 15.1 - (p.y - 5.0) * 0.51, p.y - 4.0);
	float light = (1.0 - smoothstep(0.13, 1.0, length(glass / vec2(6.7, 7.3)))) * smoothstep(0.0, 1.1, glass.y);
	float bars = smoothstep(0.01, 0.16, abs(fract(glass.x / 1.1) - 0.5));
	EMISSION = ALBEDO * vec3(0.053, 0.105, 0.17) * light * (0.32 + bars * 0.68);
	vec3 screen_x = dFdx(VERTEX);
	vec3 screen_y = dFdy(VERTEX);
	vec3 tangent = cross(screen_y, NORMAL);
	vec3 bitangent = cross(NORMAL, screen_x);
	float determinant = dot(screen_x, tangent);
	vec3 bump = dFdx(relief) * tangent + dFdy(relief) * bitangent;
	NORMAL = normalize(NORMAL * abs(determinant) - sign(determinant) * bump + NORMAL * 0.000001);
}
