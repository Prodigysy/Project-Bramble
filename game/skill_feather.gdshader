shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.78, 0.78, 0.76, 1.0);
varying vec2 vane;

void vertex() {
	vane = VERTEX.xy;
}

void fragment() {
	float across = abs(vane.x);
	float shaft = 1.0 - smoothstep(0.012, 0.042, across);
	float tip = smoothstep(0.26, 0.42, vane.y + across * 0.48);
	float edge = smoothstep(0.105, 0.20, across + vane.y * vane.y * 0.35);
	float barb = smoothstep(0.53, 1.0, cos(44.0 * (vane.y + across * 1.63)));
	float bevel = abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 enamel = mix(vec3(0.046, 0.040, 0.050), tint.rgb, 0.08 + 0.16 * bevel + 0.17 * barb);
	vec3 spine = mix(tint.rgb, vec3(0.94, 0.90, 0.82), 0.16 + 0.39 * tip);
	ALBEDO = mix(enamel, spine, max(shaft, max(tip, edge * 0.63)));
}
