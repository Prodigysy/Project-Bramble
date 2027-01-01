shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

varying float strength;
varying float style;

void vertex() {
	style = UV2.y;
	float phase = dot(VERTEX.xz, vec2(4.79, 7.12)) + VERTEX.y * 19.1;
	float size = UV2.x;
	float beat = sin(TIME * 2.4 + phase) * sin(TIME * 1.73 - phase);
	vec2 disc = (UV - 0.5) * 2.0;
	strength = COLOR.a * (0.93 + 0.07 * beat);
	vec3 center = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (style > 1.5) {
		float age = fract(phase + TIME * (0.082 + 0.031 * cos(phase)));
		float turn = age * 6.283185 + phase;
		center += vec3(cos(turn) * 0.39, age * 1.25, sin(turn * 2.0) * 0.24);
		strength *= sin(age * 3.141593) * (0.76 + 0.24 * beat);
		size *= 1.0 + 0.18 * beat;
	}
	if (style < 0.5) {
		center.xz += disc * size;
	} else {
		center += (INV_VIEW_MATRIX[0].xyz * disc.x + INV_VIEW_MATRIX[1].xyz * disc.y) * size;
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(center, 1.0);
}

void fragment() {
	vec2 disc = (UV - 0.5) * 2.0;
	float r2 = dot(disc, disc);
	float bloom = max(0.0, 1.0 - r2);
	float halo = bloom * bloom / (1.0 + r2 * 5.0);
	float speck = 1.0 - smoothstep(0.0, 0.16, r2);
	float light = style > 1.5 ? halo * 0.42 + speck : halo;
	ALBEDO = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	ALPHA = light * strength;
}
