shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform bool charging = false;
uniform float life : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	if (charging) {
		float edge = 1.0 - abs(dot(VIEW, NORMAL));
		float veins = sin(UV.y * 22.0 + life * 18.0 + sin(UV.x * 31.416) * 1.9);
		float glint = pow(max(dot(NORMAL, normalize(vec3(-0.49, 0.58, 0.66))), 0.0), 16.0);
		vec3 liquid = mix(vec3(0.017, 0.11, 0.11), vec3(0.14, 0.68, 0.45), 0.32 + veins * 0.19 + life * 0.28);
		ALBEDO = liquid + vec3(0.78, 1.0, 0.77) * (glint + pow(edge, 2.2) + 0.33 * pow(life, 6.0));
		ALPHA = (0.68 + edge * 0.32) * smoothstep(0.08, 0.35, life);
	} else {
		float along = 1.0 - UV.y;
		float end = smoothstep(0.0, 0.025, along) * (1.0 - smoothstep(0.91, 1.0, along));
		float flow = sin(along * 72.0 - TIME * 36.0 + UV.x * 17.0);
		float spray = sin(along * 145.0 - TIME * 53.0 - UV.x * 33.0);
		float pulse = (0.72 + 0.28 * smoothstep(0.0, 0.17, life)) * (1.0 - smoothstep(0.76, 1.0, life));
		float filament = smoothstep(0.12, 0.80, 0.50 + flow * 0.34 + spray * 0.16);
		ALBEDO = mix(vec3(0.23, 0.68, 0.53), vec3(0.77, 0.98, 0.85), filament);
		ALPHA = (0.25 + 0.59 * filament) * end * pulse;
	}
}
