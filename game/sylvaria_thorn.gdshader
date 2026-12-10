shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha, shadows_disabled;

uniform vec4 magic : source_color = vec4(0.83, 0.31, 0.70, 1.0);
varying vec3 local_point;
varying vec3 local_normal;

void vertex() {
	local_point = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	float shine = 0.5 + 0.5 * sin(local_point.z * 20.0 - TIME * 13.0 + local_point.x * 47.0);
	if (COLOR.r > 0.5) {
		float outline = smoothstep(0.42, 0.93, 1.0 - abs(dot(normalize(NORMAL), VIEW)));
		float blade = clamp(local_normal.x * 0.6 + local_normal.y * 0.8, 0.0, 1.0);
		float scorch = smoothstep(-0.1, 0.27, local_point.z) * 0.22;
		ALBEDO = mix(magic.rgb * 0.25, vec3(1.0, 0.81, 0.64), blade * 0.37 + shine * 0.16 + outline * 0.17 + scorch);
		ALPHA = 1.0;
	} else {
		float thread = smoothstep(0.5, 0.93, shine);
		float core = 1.0 - smoothstep(0.035, 0.44, abs(UV.x - 0.5));
		float tail = smoothstep(-1.04, -0.20, local_point.z) * (1.0 - smoothstep(-0.12, 0.19, local_point.z));
		ALBEDO = mix(magic.rgb, vec3(1.0, 0.78, 0.65), core * 0.46 + thread * 0.21);
		ALPHA = tail * core * (0.26 + thread * 0.42);
	}
}
