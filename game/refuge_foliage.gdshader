shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

void fragment() {
	vec2 p = UV - vec2(0.5, 0.0);
	float active = step(0.0, p.y);
	float midrib = 1.0 - smoothstep(0.012, 0.034 + fwidth(p.x), abs(p.x));
	float ribs = (1.0 - smoothstep(0.014, 0.044, abs(fract((p.y - abs(p.x) * 0.69) * 4.1) - 0.5)))
		* (1.0 - smoothstep(0.07, 0.36, abs(p.x)));
	float bits = sin(UV.x * 91.0 + sin(UV.y * 57.0)) * sin(UV.y * 101.0) * 0.023;
	float veins = (midrib * 0.24 + ribs * 0.16) * active * (1.0 - smoothstep(0.74, 0.99, UV.y));
	ALBEDO = COLOR.rgb * (0.93 + veins + bits);
	ROUGHNESS = 0.80 - veins * 0.48;
	EMISSION = ALBEDO * 0.085;
}
