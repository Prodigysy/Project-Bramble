shader_type canvas_item;
render_mode unshaded;

uniform sampler2D layer_atlas : source_color, filter_linear, repeat_disable;
uniform vec4 atlas_region;
uniform vec2 padding;
uniform float phase_offset;

void fragment() {
	vec2 point = (UV - padding) / (vec2(1.0) - padding * 2.0);
	float freedom = smoothstep(0.43, 0.93, 1.0 - point.y);
	float sway = TIME * 1.05 + point.x * 2.8 + phase_offset;
	point.x -= sin(sway) * 0.014 * freedom;
	point.y -= (cos(sway) * 0.022 + sin(sway * 1.63) * 0.007) * freedom;
	vec4 leaf_color = vec4(0.0);
	if (all(greaterThanEqual(point, vec2(0.0))) && all(lessThanEqual(point, vec2(1.0)))) {
		leaf_color = texture(layer_atlas, atlas_region.xy + point * atlas_region.zw);
		leaf_color.a = clamp((leaf_color.a - 0.004) / 0.996, 0.0, 1.0);
	}
	COLOR = leaf_color;
}
