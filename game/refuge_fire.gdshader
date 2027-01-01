shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

varying flat float phase;
varying flat float blaze;
varying vec2 local;

void vertex() {
	phase = INSTANCE_CUSTOM.x;
	blaze = INSTANCE_CUSTOM.z;
	float height = INSTANCE_CUSTOM.y;
	float t = TIME + phase;
	float gust = 0.075 * sin(4.5 * t) + 0.053 * sin(9.1 * t + sin(t * 3.8));
	vec3 center = MODEL_MATRIX[3].xyz;
	vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
	local = vec2(p.x * 2.4, p.y * 2.4 - 0.84);
	vec4 at = VIEW_MATRIX * vec4(center, 1.0);
	if (blaze < 1.5) {
		float wind = 0.062 * sin(TIME * 2.2 + center.z * 0.7);
		float lean = (wind + gust) * local.y;
		at.x += (local.x + lean) * height;
		at.y += local.y * (0.91 + gust) * height;
	} else {
		float age = fract(t * (0.48 + 0.065 * cos(phase)));
		at.x += age * (sin(phase * 2.1) * 0.32 + sin(t * 6.0) * 0.09);
		at.y += height * age * (1.0 + 0.22 * sin(phase));
		local = (p - vec2(0.0, 0.5)) * 2.0;
		at.xy += local * (0.042 * sin(age * PI));
	}
	POSITION = PROJECTION_MATRIX * at;
}

void fragment() {
	vec3 honey = vec3(1.0, 0.37, 0.061);
	if (blaze > 1.5) {
		ALBEDO = vec3(1.0, 0.46, 0.091) * exp(-6.3 * dot(local, local));
	} else {
		float t = TIME + phase;
		float y = clamp(local.y, 0.0, 1.0);
		float bend = 0.071 * sin(8.7 * t - y * 5.7) + 0.032 * sin(11.9 * t - y * 9.2);
		float x = local.x - y * y * bend * (1.0 + 1.5 * blaze);
		float edge = 0.207 * sqrt(max(0.0, 1.0 - pow(y, 0.87))) * smoothstep(-0.027, 0.21, y);
		float distance_to_edge = abs(x) - edge + max(0.0, local.y - 0.9) * 0.78;
		float feather = clamp(fwidth(distance_to_edge), 0.018, 0.16);
		float fire = (1.0 - smoothstep(-feather, feather, distance_to_edge)) * smoothstep(-0.055, 0.07, local.y);
		float core = 1.0 - smoothstep(0.045, 0.17, length(vec2(x, (y - 0.30) * 0.47)));
		float r = length(vec2(local.x, local.y - 0.30));
		float halo = exp(-3.9 * r) * (1.0 - smoothstep(0.65, 1.09, r));
		if (blaze > 0.5) {
			vec3 hot = mix(vec3(0.7, 0.106, 0.011), vec3(0.84, 0.365, 0.081), core);
			ALBEDO = hot * (fire * 0.78 + halo * 0.29);
		} else {
			ALBEDO = mix(honey, vec3(1.0, 0.91, 0.56), core) * fire + honey * halo * 0.54;
		}
	}
	ALPHA = 1.0;
}
