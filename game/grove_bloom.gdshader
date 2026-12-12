shader_type spatial;
render_mode cull_disabled;
uniform float bloom;
uniform float level;
uniform bool flowers;

void vertex() {
	if (flowers) {
		float soil = VERTEX.z < 4.4 ? 0.64 : 0.135;
		float opening = smoothstep(0.0, 0.62, bloom - 0.18 * (1.0 + sin(VERTEX.x * 1.27)));
		VERTEX.y = mix(soil - 0.12, VERTEX.y, opening);
	}
}

void fragment() {
	ALBEDO = mix(COLOR.rgb, COLOR.rgb * COLOR.rgb, 0.49) * 0.86;
	EMISSION = ALBEDO * (level + bloom * 0.45);
	ROUGHNESS = 0.53;
}
