shader_type spatial;
render_mode cull_disabled;

uniform sampler2D source_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 hero_position = vec3(-200.0, 0.0, -200.0);
varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 source = texture(source_texture, UV).rgb;
	vec3 camera_axis = INV_VIEW_MATRIX[2].xyz;
	float rise = world_position.y - hero_position.y;
	vec2 ground = world_position.xz - camera_axis.xz * (rise - 0.45) / max(camera_axis.y, 0.1);
	float reveal = 1.0 - smoothstep(0.33, 1.20, distance(ground, hero_position.xz));
	float dither = fract(dot(mod(floor(FRAGCOORD.xy), 4.0), vec2(0.75487766, 0.56984029)));
	if (rise > 0.70 && dither < reveal * 0.81) {
		discard;
	}
	float lightness = dot(source, vec3(0.30, 0.56, 0.14));
	ALBEDO = mix(source * vec3(0.66, 0.64, 0.58), vec3(0.23, 0.19, 0.15) * (0.40 + lightness * 1.56), 0.57);
	ROUGHNESS = 0.91;
}
