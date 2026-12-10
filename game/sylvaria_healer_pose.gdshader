shader_type spatial;
render_mode cull_disabled;

uniform sampler2D bark_color : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D bark_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform float bottom;
uniform float height;
uniform float unfold = 0.0;
uniform float gather = 0.0;
uniform float release = 0.0;
uniform float clock = 0.0;
varying float stem;

void vertex() {
	stem = clamp((VERTEX.y - bottom) / height, 0.0, 1.0);
	float crown = smoothstep(0.10, 0.76, stem);
	float growth = mix(0.32, 1.0, unfold);
	float wave = sin(clock * 2.8 + VERTEX.x * 11.0 + stem * 3.0) * 0.026;
	float flare = 1.0 + crown * (0.25 * release - 0.21 * gather + wave * unfold);
	float bow = crown * (0.13 * gather - 0.035 * release + 0.032 * (1.0 - unfold));
	VERTEX.x *= flare * mix(0.60, 1.0, unfold);
	VERTEX.z = VERTEX.z * flare + bow;
	VERTEX.y = bottom + height * stem * growth * (1.0 + crown * (0.11 * release - 0.18 * gather));
	NORMAL = normalize(NORMAL - vec3(0.0, NORMAL.z * bow * 1.7, 0.0));
}

void fragment() {
	vec3 bark = texture(bark_color, UV).rgb;
	float buds = smoothstep(0.26, 0.63, stem) * smoothstep(0.10, 0.30, bark.g - bark.b + 0.15);
	float ritual = 0.11 + 0.36 * gather + 0.24 * release;
	ALBEDO = bark * vec3(0.95, 1.04, 0.94);
	NORMAL_MAP = texture(bark_normal, UV).rgb;
	NORMAL_MAP_DEPTH = 0.60;
	ROUGHNESS = 0.84;
	METALLIC = 0.03;
	EMISSION = vec3(0.20, 0.44, 0.31) * buds * ritual;
}
