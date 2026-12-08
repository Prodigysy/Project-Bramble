shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float age = 0.0;
uniform float duration = 1.0;
uniform float drift_seed = 0.0;
uniform float fume_hint : hint_range(0.0, 1.0) = 0.0;

float hash_cloud(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float smoke_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash_cloud(cell), hash_cloud(cell + vec2(1.0, 0.0)), f.x),
		mix(hash_cloud(cell + vec2(0.0, 1.0)), hash_cloud(cell + 1.0), f.x), f.y
	);
}

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float spread = mix(0.23, 1.0, 1.0 - exp(-10.0 * age));
	float life = 1.0 - smoothstep(duration * 0.70, duration, age);
	vec2 p = ((UV - vec2(0.5, 0.67)) * vec2(2.07, 2.34)) / spread;
	p.y += min(age, 0.54) * 0.42;
	vec2 drift = vec2(age * 0.54 + drift_seed, age * 0.80);
	float n = 0.58 * smoke_noise(p * 4.2 + drift) + 0.27 * smoke_noise(p * 9.0 - drift * 1.4) + 0.15 * smoke_noise(p * 20.0 + drift);
	float lobes = sin(atan(p.y, p.x + 0.00001) * 5.0 + drift_seed) * 0.093;
	float envelope = length(p * vec2(1.0, 1.06)) + lobes + (n - 0.5) * 0.58;
	float puff = 1.0 - smoothstep(0.06, 0.63, length(p - vec2(-0.49, -0.10 - sin(drift.x) * 0.08)));
	puff = max(puff, 1.0 - smoothstep(0.09, 0.63, length(p - vec2(0.47, 0.025 + cos(drift.x) * 0.08))));
	puff = max(puff, 1.0 - smoothstep(0.12, 0.78, length(p - vec2(0.0, -0.31))));
	float smoke = (1.0 - smoothstep(0.30, 1.06, envelope)) * (0.52 + 0.60 * smoothstep(0.10, 0.78, n));
	smoke = max(smoke, puff * (0.14 + n * 0.39));
	float core = exp(-age * 5.5) * (1.0 - smoothstep(0.08, 0.57, envelope)) * n;
	vec2 grain = (p + vec2(age * 0.13, age * 0.42)) * 14.0;
	float seed = hash_cloud(floor(grain) + drift_seed);
	float motes = (1.0 - smoothstep(0.052, 0.15, length(fract(grain) - vec2(seed, fract(seed * 3.84)))))
		* step(0.71, seed) * (1.0 - smoothstep(0.45, 1.06, length(p)));
	vec3 olive = vec3(0.18, 0.255, 0.067);
	vec3 acid = vec3(0.73, 0.83, 0.32);
	ALBEDO = mix(olive, acid, clamp(n * 0.86 + core * 0.68 + motes * 0.43, 0.0, 1.0));
	ALPHA = min(0.74, smoke * (0.89 + core * 0.37) + motes * 0.50) * life;
	if (fume_hint > 0.0) {
		ALBEDO = mix(vec3(0.78, 0.58, 0.20), acid, fume_hint);
		ALPHA = motes * fume_hint * 0.86;
	}
}
