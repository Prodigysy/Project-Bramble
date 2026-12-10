shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float safe_radius = 5.8;
uniform float outer_radius = 8.6;
uniform float state = 0.0;
uniform bool thorns = false;
varying vec2 ground;
varying float tip;

float line(float value, float width) {
	return 1.0 - smoothstep(width * 0.38, width, abs(value));
}

void vertex() {
	ground = VERTEX.xz;
	tip = COLOR.r;
	if (thorns) {
		float phase = atan(VERTEX.z, VERTEX.x);
		float rise = smoothstep(0.52, 1.14, state + 0.15 * sin(phase * 7.0));
		VERTEX.y *= rise * (0.86 + 0.14 * sin(phase * 11.0 - state * 7.0));
	}
}

void fragment() {
	float distance_from_center = length(ground);
	float depth = clamp((distance_from_center - safe_radius) / (outer_radius - safe_radius), 0.0, 1.0);
	float angle = atan(ground.y, ground.x);
	float charge = min(state, 1.0);
	float active = step(1.0, state);
	float clock = max(0.0, state - 1.0);
	vec3 bark = vec3(0.14, 0.038, 0.11);
	vec3 sap = vec3(0.87, 0.21, 0.39);
	vec3 glow = vec3(1.0, 0.54, 0.43);
	if (thorns) {
		float ember = sin(angle * 17.0 - clock * 5.0) * 0.5 + 0.5;
		ALBEDO = mix(bark * 0.86, mix(sap, glow, ember * 0.46), tip * tip);
		ALPHA = smoothstep(0.53, 0.96, state) * (0.70 + tip * 0.28);
	} else {
		float bulge = sin(depth * 13.0 + angle * 9.0) * 0.28 + sin(angle * 21.0 + depth * 7.0) * 0.21;
		float branch = line(sin(angle * 19.0 + depth * 3.2 + bulge), 0.23);
		branch += line(sin(angle * 37.0 - depth * 5.6 + bulge), 0.13) * 0.38;
		float closing = 1.0 - charge;
		float reach = smoothstep(closing - 0.13, closing + 0.09, depth);
		float wave = line(depth - closing + 0.026 * sin(angle * 8.0), 0.078) * (1.0 - active);
		float heartbeat = pow(0.5 + 0.5 * sin(depth * 12.0 - clock * 10.1 + sin(angle * 9.0) * 0.50), 5.0) * active;
		float boundary = line(distance_from_center - safe_radius, 0.075);
		float braid = line(distance_from_center - safe_radius - 0.12 - 0.036 * sin(angle * 25.0 - state * 7.0), 0.037);
		float shimmer = 0.56 + 0.44 * pow(0.5 + 0.5 * sin(angle * 13.0 - state * 8.0), 4.0);
		float veins = branch * reach * (0.26 + 0.70 * heartbeat);
		float bright = clamp(wave * 0.66 + boundary * (0.54 + active * 0.35) + braid * 0.41 * shimmer + veins * 0.49, 0.0, 1.0);
		float haze = reach * (0.08 + 0.20 * charge + heartbeat * 0.09);
		ALBEDO = mix(bark, mix(sap, glow, bright * bright), smoothstep(0.0, 0.76, bright + veins * 0.15));
		ALPHA = clamp(haze + bright * 0.59, 0.0, 0.81) * smoothstep(0.0, 0.16, charge);
	}
}
