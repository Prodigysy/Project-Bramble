shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;

uniform sampler2D conservatory : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 backdrop_center;
uniform vec3 backdrop_up;
uniform vec2 backdrop_size;
uniform float arena_radius;

varying vec3 world_position;
varying vec2 ground_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ground_position = VERTEX.xz;
}

void fragment() {
	vec3 offset = world_position - backdrop_center;
	vec2 picture_uv = vec2(offset.x, -dot(offset, backdrop_up)) / backdrop_size + 0.5;
	vec3 garden = texture(conservatory, picture_uv).rgb * vec3(0.82, 0.74, 0.79);
	float distance_to_wall = length(ground_position) - arena_radius;
	float patches = sin(ground_position.x * 2.8 + cos(ground_position.y * 3.1))
		* cos(ground_position.y * 2.2 + sin(ground_position.x * 4.3));
	float cobble = smoothstep(-0.2, 0.45, patches);
	vec3 foundation = garden * mix(vec3(0.74, 0.71, 0.57), vec3(1.19, 1.09, 0.87), cobble);
	float contact = smoothstep(-0.12, 0.52, distance_to_wall);
	ALBEDO = foundation * mix(0.57, 1.0, contact);
	ALPHA = 1.0 - smoothstep(0.45, 3.8 + 0.6 * patches, distance_to_wall);
}
