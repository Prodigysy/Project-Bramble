shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform bool breaking = false;
uniform float lane_x = 0.0;
uniform float half_width = 2.2;
uniform float front_z = 0.0;
uniform float surge_length = 3.6;
uniform float clock = 0.0;
uniform float warning_progress = 0.0;
varying vec3 world_point;

float crest_offset(float side, float across) {
	return across * across * 0.36 + sin(side * 6.7 - clock * 4.2) * 0.13 + cos(side * 15.1 + clock * 7.1) * 0.047;
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (breaking) {
		float side = world_point.x - lane_x;
		float across = abs(side) / half_width;
		float behind = front_z - world_point.z - crest_offset(side, across);
		float curl = exp(-pow(abs(behind - surge_length * 0.105) / (surge_length * 0.134), 2.0));
		float tail = 1.0 - smoothstep(surge_length * 0.21, surge_length * 0.96, abs(behind));
		float taper = (1.0 - smoothstep(0.60, 1.0, across)) * smoothstep(0.0, surge_length * 0.15, behind);
		VERTEX.y += (curl * 0.39 + tail * (0.057 + sin(behind * 11.0 + side * 4.6) * 0.027)) * taper;
	}
}

void fragment() {
	float side = world_point.x - lane_x;
	float across = abs(side) / half_width;
	float edge = 1.0 - smoothstep(0.89, 1.0, across);
	float drift = world_point.z - clock * 5.2;
	float grain = sin(side * 18.6 + drift * 2.6 + sin(drift * 4.9 - side * 4.1) * 1.8);
	float strip = 0.49 + grain * 0.26 + sin(side * 5.1 - drift * 10.1 + sin(side * 8.7) * 1.3) * 0.22;
	vec3 foam = vec3(0.78, 0.97, 0.90);
	if (breaking) {
		float behind = front_z - world_point.z - crest_offset(side, across);
		float spread = 1.0 - smoothstep(0.52 + behind * 0.10, 1.0, across);
		float body = smoothstep(-0.02, surge_length * 0.11, behind) * (1.0 - smoothstep(surge_length * 0.40, surge_length * 0.99, behind));
		float lip = 1.0 - smoothstep(surge_length * 0.057, surge_length * 0.19, abs(behind - surge_length * 0.11));
		float ropes = smoothstep(0.53, 0.97, strip) * body * spread;
		float churn = clamp(lip * (0.61 + strip * 0.48) + ropes * 0.40, 0.0, 1.0);
		float spray = smoothstep(0.77, 0.99, strip) * (1.0 - smoothstep(0.0, 0.31, abs(behind)));
		ALBEDO = mix(vec3(0.07, 0.39, 0.36), foam, max(churn, spray * 0.58));
		ALPHA = clamp(max(body * 0.58 + lip * 0.41, spray * 0.78), 0.0, 0.95) * edge * spread;
	} else {
		float rail = smoothstep(0.78, 0.94, across) * edge;
		float centre = 1.0 - smoothstep(0.05, 0.36, across);
		float current = 0.5 + 0.5 * sin(world_point.z * 4.3 - clock * 11.3 + across * across * 5.2);
		float line = smoothstep(0.59, 0.95, current);
		float charge = 0.59 + warning_progress * 0.41;
		ALBEDO = mix(vec3(0.15, 0.52, 0.48), foam, max(rail * 0.70, line * centre * 0.63));
		ALPHA = (0.12 * edge + rail * 0.51 + centre * line * 0.42) * charge;
	}
}
