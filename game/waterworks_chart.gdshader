shader_type canvas_item;
render_mode unshaded;

uniform sampler2D terrain_mask : filter_linear, repeat_disable;
uniform vec2 map_dimensions;
uniform vec2 chart_size;
uniform float margin_px = 8.0;
uniform bool expanded = false;


float grain(vec2 point) {
	vec3 value = fract(vec3(point.xyx) * 0.1031);
	value += dot(value, value.yzx + 33.33);
	return fract((value.x + value.y) * value.z);
}


float noise_at(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(
		mix(grain(cell), grain(cell + vec2(1.0, 0.0)), blend.x),
		mix(grain(cell + vec2(0.0, 1.0)), grain(cell + vec2(1.0, 1.0)), blend.x),
		blend.y
	);
}


void fragment() {
	vec2 pixel = UV * chart_size;
	vec2 cells = (pixel - vec2(margin_px)) / (chart_size - 2.0 * margin_px) * map_dimensions;
	vec2 lookup = cells / map_dimensions;
	float wet_bank = max(texture(terrain_mask, lookup - 0.8 / map_dimensions).g,
		texture(terrain_mask, lookup + 0.8 / map_dimensions).g);
	vec2 drift = vec2(noise_at(cells * 0.48), noise_at(cells * 0.48 + 14.3)) - 0.5;
	vec3 terrain = texture(terrain_mask, (cells + drift * mix(0.13, 1.25, wet_bank)) / map_dimensions).rgb;
	float mottling = noise_at(cells * 0.43);
	float shoreline = terrain.r - 0.535 + (mottling - 0.5) * 0.052;
	float edge = max(fwidth(shoreline) * 0.7, 0.028);
	float land = smoothstep(-edge, edge, shoreline);
	float waterline = 1.0 - smoothstep(edge, 0.24 + edge, abs(shoreline + 0.14));
	float bank = smoothstep(-0.49, -0.07, shoreline);

	vec3 water = mix(vec3(0.065, 0.105, 0.132), vec3(0.154, 0.254, 0.276), bank * 0.68 + mottling * 0.28);
	float wave = sin(cells.y * 6.0 + sin(cells.x * 0.44 + cells.y * 0.68) * 1.45);
	float wave_break = smoothstep(0.51, 0.76, noise_at(cells * vec2(0.61, 0.99)));
	water += vec3(0.020, 0.034, 0.035) * smoothstep(0.84, 0.98, wave) * wave_break;
	water += vec3(0.040, 0.065, 0.068) * waterline;

	float silt = terrain.g / max(0.01, terrain.r);
	float timber = terrain.b / max(0.01, terrain.r);
	vec3 ground = mix(vec3(0.420, 0.365, 0.278), vec3(0.303, 0.333, 0.259), silt);
	ground = mix(ground, vec3(0.545, 0.381, 0.222), timber);
	float coastline = 1.0 - smoothstep(edge * 0.5, 0.16 + edge, abs(shoreline));
	ground += vec3(0.19, 0.15, 0.091) * coastline;
	ground += (mottling - 0.5) * 0.12 + (noise_at(cells * 3.38) - 0.5) * 0.055;
	float relief = sin(cells.y * 1.75 + cells.x * 0.31 + mottling * 8.0);
	ground -= vec3(0.039, 0.033, 0.022) * smoothstep(0.86, 0.99, relief) * silt * mottling;

	vec3 ink = mix(water, ground, land);
	float falloff = smoothstep(0.66, 1.31, length((UV - 0.5) * 2.0));
	ink *= 1.0 - falloff * 0.21;
	ink += (grain(floor(pixel * 1.15)) - 0.5) * 0.022;

	if (expanded) {
		float alpha = land * 0.26 + coastline * 0.25 + waterline * 0.16;
		vec3 chart = mix(vec3(0.41, 0.62, 0.68), ink * 0.78 + vec3(0.24, 0.22, 0.18), land);
		chart = mix(chart, vec3(0.77, 0.68, 0.51), coastline * 0.75);
		COLOR = vec4(chart, alpha);
	} else {
		vec2 corner = abs(pixel - chart_size * 0.5) - chart_size * 0.5 + 7.0;
		float shape = length(max(corner, vec2(0.0))) + min(max(corner.x, corner.y), 0.0) - 7.0;
		float trim = smoothstep(-2.0, -0.85, shape);
		ink = mix(ink, vec3(0.45, 0.36, 0.24), trim * 0.68);
		COLOR = vec4(ink, 1.0 - smoothstep(-0.75, 0.75, shape));
	}
}
