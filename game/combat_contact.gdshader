shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float combat_time;
varying vec3 effect;
varying vec4 pigment;

float grain(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	v += dot(v, v.yxz + 33.33);
	return fract((v.x + v.y) * v.z);
}

float mist(vec2 p) {
	vec2 tile = floor(p);
	vec2 k = fract(p);
	k = k * k * (3.0 - 2.0 * k);
	return mix(mix(grain(tile), grain(tile + vec2(1.0, 0.0)), k.x),
		mix(grain(tile + vec2(0.0, 1.0)), grain(tile + 1.0), k.x), k.y);
}

void vertex() {
	float form = INSTANCE_CUSTOM.x;
	float age = combat_time - INSTANCE_CUSTOM.y - INSTANCE_CUSTOM.w;
	float t = INSTANCE_CUSTOM.z > 0.0 ? clamp(age / INSTANCE_CUSTOM.z, 0.0, 1.0) : 1.0;
	float seed = fract(float(INSTANCE_ID) * 0.618034 + INSTANCE_CUSTOM.w * 17.0);
	effect = vec3(form, t, seed);
	pigment = COLOR;
	vec3 center = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	float height = length(MODEL_MATRIX[1].xyz);
	float travel = length(MODEL_MATRIX[2].xyz);
	vec3 heading = MODEL_MATRIX[0].xyz / max(size, 0.001);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	float turn = 0.0;
	float ease = t * (2.0 - t);
	float width = 1.0;
	vec3 path = heading * travel;
	center.y += height;
	if (form < 0.5) {
		center += INV_VIEW_MATRIX[2].xyz * travel;
		turn = seed * 1.5 - 0.75;
		size *= 0.56 + 0.64 * ease;
	} else if (form < 1.5) {
		float lift = 0.40 + 1.48 * seed;
		center += path * (0.20 + 0.80 * t);
		center.y += lift * t * (1.0 - t) - height * t * t;
		path.y = lift * (1.0 - 2.0 * t) - height * 2.0 * t;
		turn = atan(dot(path, up), dot(path, right));
		width = 0.43 + 0.34 * t;
		size *= 1.17 - 0.35 * t;
	} else if (form < 2.5) {
		center += path * (0.08 + 0.92 * ease);
		center.y += height * (seed - 0.52) + (0.19 + seed) * ease - 0.61 * t * t;
		turn = 6.28 * seed + (seed - 0.51) * 8.0 * t;
		size *= 1.0 - 0.76 * t * t;
		width = 0.38 + 0.48 * abs(cos(5.3 * t + seed * 15.0));
	} else if (form < 3.5) {
		float lift = 0.14 + 0.49 * seed;
		center += INV_VIEW_MATRIX[2].xyz * height * 0.63;
		center += path * ease;
		center.y += lift * ease - 0.32 * t * t;
		path = path * (2.0 - 2.0 * t) + vec3(0.0, lift * (2.0 - 2.0 * t) - 0.64 * t, 0.0);
		turn = atan(dot(path, up), dot(path, right));
		width = 0.23;
		size *= 1.0 - 0.54 * t;
	} else if (form < 4.5) {
		center += path * ease;
		center.y += t * 0.27;
		turn = seed * 6.28 + t * 0.43;
		size *= 0.52 + ease * 0.76;
	} else if (form < 5.5) {
		center += path;
		center.y = MODEL_MATRIX[3].y + 0.038;
		right = heading;
		up = vec3(-heading.z, 0.0, heading.x);
		width = 0.78;
		size *= 0.65 + 0.35 * smoothstep(0.0, 0.2, t);
	} else {
		center += INV_VIEW_MATRIX[2].xyz * travel;
		size *= form < 6.5 ? 0.76 + 0.28 * ease : 1.22 - 0.34 * ease;
	}
	float c = cos(turn);
	float s = sin(turn);
	vec2 q = mat2(vec2(c, s), vec2(-s, c)) * (VERTEX.xy * vec2(1.0, width));
	vec3 world = center + (q.x * right + q.y * up) * size * (1.0 - step(1.0, t));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float form = effect.x;
	float t = effect.y;
	float seed = effect.z;
	float mask;
	vec3 tint = pigment.rgb;
	if (form < 0.5) {
		float r = length(p);
		float star = min(abs(p.x) + 0.09 * abs(p.y), abs(p.y) + 0.13 * abs(p.x));
		float point = (1.0 - smoothstep(0.02, 0.16, star)) * (1.0 - smoothstep(0.11, 0.93, r));
		float glow = max(0.0, 1.0 - r);
		mask = (glow * glow * 0.78 + point) * (1.0 - t * t);
		tint = mix(tint, vec3(1.0, 0.97, 0.83), point);
	} else if (form < 1.5) {
		float vein = length(vec2(p.x, (p.y + 0.18 * p.x * p.x) / (0.62 + 0.38 * p.x)));
		mask = (1.0 - smoothstep(0.57, 0.93, vein)) * (1.0 - smoothstep(0.76, 1.0, t));
		tint *= 0.83 + 0.33 * p.x - 0.27 * p.y;
		tint += vec3(0.41, 0.18, 0.08) * (1.0 - smoothstep(0.0, 0.33, length(p - vec2(0.36, -0.22))));
	} else if (form < 2.5) {
		float rib = p.y + p.x * (seed - 0.5) * 0.85;
		float chip = max(abs(p.x + 0.21 * rib), 0.54 * abs(p.x) + abs(rib));
		mask = (1.0 - smoothstep(0.59, 0.87, chip)) * (1.0 - smoothstep(0.61, 1.0, t));
		tint *= 0.71 + step(0.0, rib) * 0.58;
		tint += vec3(0.78, 0.49, 0.16) * (1.0 - smoothstep(0.0, 0.43, t)) * (1.0 - abs(p.x));
	} else if (form < 3.5) {
		float streak = abs(p.y) + 0.47 * abs(p.x);
		mask = (1.0 - smoothstep(0.21, 0.62, streak)) * (1.0 - t);
		tint = mix(tint, vec3(1.0, 0.97, 0.89), (1.0 - smoothstep(0.06, 0.39, streak)) * 0.82);
	} else if (form < 4.5) {
		float swirl = mist(p * 3.0 + vec2(seed * 26.0, t * 1.12));
		float curl = mist(p * 6.5 + swirl * 2.1 - seed * 17.0);
		float cloud = 0.69 * swirl + 0.31 * curl;
		float radius = length(p);
		float cinder = smoothstep(0.75, 0.88, mist(p * 12.0 - seed * 31.0)) * smoothstep(0.18, 0.6, radius);
		float vapor = 1.0 - smoothstep(0.04, 0.80, radius - 0.69 * cloud + 0.26);
		mask = (vapor + cinder) * (1.0 - smoothstep(0.71, 0.98, radius)) * (1.0 - t * t);
		tint = mix(tint * 0.69, vec3(0.98, 0.64, 0.32), clamp(smoothstep(0.45, 0.86, cloud) * (1.0 - t) + cinder, 0.0, 1.0));
	} else if (form < 5.5) {
		float dist = length(p + vec2(0.19, 0.0));
		float spray = mist(p * 9.0 + seed * 71.0) + 0.36 * mist(p * 26.0);
		float edge = spray + 0.60 - 1.02 * dist;
		mask = smoothstep(0.83, 1.01, edge) * (1.0 - smoothstep(0.68, 0.97, length(p)));
		mask *= smoothstep(0.02, 0.17, t) * (1.0 - smoothstep(0.31, 1.0, t));
		tint *= 0.30 + 0.59 * spray;
	} else if (form < 6.5) {
		vec2 q = abs(p);
		float hex = max(q.x, dot(q, vec2(0.50, 0.866)));
		float shell = 1.0 - smoothstep(0.018, 0.094, abs(hex - 0.69));
		float facet = smoothstep(0.04, 0.23, q.x) * (1.0 - smoothstep(0.29, 0.42, q.y) * smoothstep(0.32, 0.47, q.x));
		mask = (shell * facet + 0.28 * smoothstep(0.18, 0.78, hex) * (1.0 - smoothstep(0.65, 0.90, hex))) * (1.0 - t * t);
		tint = mix(tint, vec3(0.93, 0.96, 1.0), shell * 0.46);
	} else {
		vec2 q = abs(p);
		float edge = q.x + 0.58 * q.y * q.y;
		float arc = (1.0 - smoothstep(0.01, 0.11, abs(edge - 0.69))) * (1.0 - smoothstep(0.10, 0.68, q.y));
		float halo = (1.0 - smoothstep(0.03, 0.32, abs(edge - 0.70))) * (1.0 - smoothstep(0.11, 0.70, q.y));
		mask = (arc + halo * 0.45) * (1.0 - t * t);
		tint = mix(tint, vec3(1.0, 0.88, 0.58), arc * (1.0 - t));
	}
	ALBEDO = tint;
	ALPHA = clamp(mask * pigment.a, 0.0, 1.0);
}
