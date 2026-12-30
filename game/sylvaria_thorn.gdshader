shader_type spatial;
render_mode unshaded, cull_disabled, depth_prepass_alpha, shadows_disabled;

uniform vec4 magic : source_color = vec4(1.0, 0.18, 0.49, 1.0);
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
		float tip = smoothstep(-0.19, 0.16, local_point.z);
		float light = clamp(0.21 + blade * 0.42 + shine * 0.22 + tip * 0.55, 0.0, 1.0);
		vec3 edge = mix(magic.rgb, vec3(0.23, 0.027, 0.042), outline * 0.64);
		ALBEDO = mix(edge, vec3(1.0, 0.95, 0.69), light * (1.0 - 0.71 * outline));
		ALPHA = 1.0;
	} else {
		float thread = smoothstep(0.5, 0.93, shine);
		float core = 1.0 - smoothstep(0.035, 0.44, abs(UV.x - 0.5));
		float tail = smoothstep(-1.04, -0.20, local_point.z) * (1.0 - smoothstep(-0.12, 0.19, local_point.z));
		ALBEDO = mix(magic.rgb, vec3(1.0, 0.78, 0.65), core * 0.46 + thread * 0.21);
		ALPHA = tail * core * (0.58 + thread * 0.36);
	}
}
