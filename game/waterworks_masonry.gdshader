shader_type spatial;
render_mode cull_disabled;

uniform vec4 tint : source_color = vec4(0.42, 0.41, 0.34, 1.0);
uniform bool metal = false;
uniform bool timber = false;
uniform bool bark = false;
uniform bool bank = false;
varying vec3 world_position;
varying vec3 world_normal;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(47.31, 123.27))) * 15413.47);
}

float stain(vec2 p) {
	vec2 tile = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(
		mix(grain(tile), grain(tile + vec2(1.0, 0.0)), f.x),
		mix(grain(tile + vec2(0.0, 1.0)), grain(tile + vec2(1.0, 1.0)), f.x), f.y
	);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 color = tint.rgb * COLOR.rgb;
	if (metal) {
		vec2 uv = world_position.xz + world_position.y * vec2(0.79, 0.61);
		float pits = stain(uv * 35.0);
		float age = stain(uv * 4.5) * 0.55 + stain(uv * 12.0) * 0.30 + pits * 0.15;
		color = mix(color, vec3(0.163,0.271,0.232), smoothstep(0.47,0.83,age) * 0.82);
		color *= 0.68 + pits * 0.36 + age * 0.23;
		METALLIC = 0.28;
		ROUGHNESS = 0.35 + age * 0.38;
	} else if (bark) {
		vec2 grain_uv = vec2(UV.x * 23.0, world_position.y * 1.7);
		float coarse = stain(world_position.xz * 4.4 + world_position.y * 0.62);
		float bark_grain = stain(grain_uv + vec2(coarse * 0.6, 0.0));
		float furrow = pow(0.5 + 0.5 * sin((grain_uv.x + bark_grain * 0.21) * 6.2831853), 9.0);
		color *= 0.69 + bark_grain * 0.29 + coarse * 0.27 - furrow * 0.18;
		color = mix(color, color * vec3(0.73, 1.02, 0.66), smoothstep(0.52, 0.79, coarse) * 0.73);
		ROUGHNESS = 0.84 + coarse * 0.12;
	} else if (timber) {
		float tone = stain(world_position.xz * 2.5);
		vec2 grain_uv = vec2(UV.x * 21.0 + tone * 2.1, UV.y * 1.6);
		vec2 plane = mix(world_position.xy,world_position.zy,abs(world_normal.x));
		plane = mix(plane,world_position.xz,abs(world_normal.y));
		float pores = stain(plane * vec2(36.0,26.0));
		float streaks = stain(plane * vec2(27.0,3.8) + tone * 1.3);
		float fiber = stain(grain_uv);
		float split = sin(grain_uv.x * 6.0 + fiber * 5.0) * 0.5 + 0.5;
		color *= 0.56 + fiber * 0.23 + split * 0.08 + streaks * 0.31 + pores * 0.22;
		ROUGHNESS = 0.84 + fiber * 0.11;
	} else {
		vec2 p = mix(world_position.zy, world_position.xy, abs(world_normal.z));
		p = mix(p, world_position.xz, abs(world_normal.y));
		float rubble = stain(p * 4.6);
		float grit = stain(p * 23.0);
		float seams = 1.0;
		if (!bank) {
			vec2 units = (p + rubble * 0.062) / vec2(0.82, 0.36);
			units.x += 0.5 * mod(floor(units.y), 2.0);
			vec2 cell = fract(units);
			vec2 distance_to_edge = min(cell, 1.0 - cell);
			seams = smoothstep(0.008, 0.031, min(distance_to_edge.x, distance_to_edge.y));
		}
		float wet = smoothstep(0.45, 0.78, stain(world_position.xz * 0.63) * 0.67 + rubble * 0.33);
		if (bank) {
			wet = max(wet, 1.0 - smoothstep(-0.49, -0.06, world_position.y));
		}
		color *= mix(0.50 + grit * 0.13, 0.67 + rubble * 0.33 + grit * 0.33, seams);
		color *= mix(vec3(1.0), vec3(0.52, 0.71, 0.65), wet * 0.76);
		ROUGHNESS = mix(0.92, 0.65, wet);
	}
	ALBEDO = color;
}
