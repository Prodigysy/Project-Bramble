shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

uniform vec4 spell_color : source_color = vec4(0.65, 0.21, 0.88, 1.0);
uniform float energy : hint_range(0.0, 1.0) = 0.0;
uniform float clock = 0.0;

void vertex() {
	mat4 billboard = INV_VIEW_MATRIX;
	billboard[0].xyz *= length(MODEL_MATRIX[0].xyz);
	billboard[1].xyz *= length(MODEL_MATRIX[1].xyz);
	billboard[2].xyz *= length(MODEL_MATRIX[2].xyz);
	billboard[3] = MODEL_MATRIX[3];
	MODELVIEW_MATRIX = VIEW_MATRIX * billboard;
}

void fragment() {
	vec2 point = (UV - 0.5) * 2.0;
	float radius = length(point);
	float angle = atan(point.y, point.x);
	float halo = 1.0 - smoothstep(0.18, 0.81, radius);
	float core = 1.0 - smoothstep(0.03, 0.27, radius);
	float orbit = 1.0 - smoothstep(0.03, 0.13, abs(radius - (0.54 + 0.045 * sin(angle * 4.0 - clock * 7.0))));
	float sparks = smoothstep(0.76, 0.96, sin(angle * 5.0 + clock * 9.0) * 0.5 + 0.5);
	float tails = smoothstep(0.44, 0.87, sin(angle * 3.0 - clock * 6.0) * 0.5 + 0.5) * halo;
	ALBEDO = mix(spell_color.rgb, vec3(1.0, 0.96, 0.86), core * 0.87 + sparks * 0.10);
	ALPHA = energy * (halo * 0.21 + core * 0.78 + orbit * (0.10 + sparks * 0.48) + tails * 0.21);
}
