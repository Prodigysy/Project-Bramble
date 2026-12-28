shader_type spatial;
render_mode unshaded, cull_back, depth_prepass_alpha, shadows_disabled, fog_disabled;

uniform float opacity = 1.0;
uniform float pulse = 0.0;
uniform float elapsed = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float veil = sin(world_pos.y * 9.0 - elapsed * 4.2 + sin(world_pos.x * 13.6 + world_pos.z * 15.1) * 2.8);
	float fade = smoothstep(0.02, 0.45, world_pos.y + 0.13 * veil);
	float glint = smoothstep(0.33, 1.0, pulse);
	float high = smoothstep(0.43, 1.12, world_pos.y);
	vec3 cloth = mix(vec3(0.038, 0.032, 0.046), vec3(0.28, 0.29, 0.33), clamp(0.41 + NORMAL.y * 0.37 + veil * 0.12, 0.0, 1.0));
	vec3 edge = mix(vec3(0.77, 0.80, 0.83), vec3(0.92, 0.34, 0.29), pulse);
	float silver = smoothstep(0.13, 0.82, rim) * (0.76 + 0.23 * high + veil * 0.08);
	ALBEDO = mix(cloth, edge, clamp(silver + high * 0.13 + glint * 0.21, 0.0, 1.0));
	ALPHA = opacity * (0.23 + 0.77 * fade) * (0.78 + rim * 0.22);
}
