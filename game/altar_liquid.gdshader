shader_type spatial;

uniform float charge : hint_range(0.0, 1.0) = 0.0;
varying vec2 liquid_position;

void vertex() {
	liquid_position = VERTEX.xz;
}

void fragment() {
	float ripple = sin(length(liquid_position) * 29.0 - TIME * 2.4 + sin(liquid_position.x * 17.0));
	float glint = smoothstep(0.35, 0.93, ripple) * 0.20;
	ALBEDO = mix(vec3(0.32, 0.10, 0.018), vec3(0.96, 0.48, 0.085), 0.26 + 0.4 * charge + glint);
	EMISSION = ALBEDO * (0.25 + 0.5 * charge);
	ROUGHNESS = 0.24;
}
