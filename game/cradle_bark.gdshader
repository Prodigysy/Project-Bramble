shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float scorch = 0.0;
uniform float gleam = 0.0;
uniform vec3 hero = vec3(-1000.0);
varying vec3 stone;
varying float deep_fog;
varying vec3 hero_view;

void vertex() {
	stone = VERTEX;
	hero_view = (VIEW_MATRIX * vec4(hero, 1.0)).xyz;
	deep_fog = smoothstep(0.12, 3.8, -(MODEL_MATRIX * vec4(VERTEX, 1.0)).y);
}

void fragment() {
	vec3 delta = VERTEX - hero_view;
	float gap = length(vec2(delta.x * 1.24, delta.y));
	if (delta.z > -0.46 && gap < 1.26) {
		float fade = smoothstep(0.65, 1.26, gap);
		float grain_mask = fract(52.982 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711, 0.0058388))));
		if (fade < grain_mask) {
			discard;
		}
	}
	vec2 uv = vec2(stone.x + stone.z * 0.61, stone.y * 0.73 + stone.z * 0.42 - stone.x * 0.26);
	float deep = texture(grain, uv * 0.27).r;
	float knot = texture(grain, uv * vec2(0.7, 0.29) + deep * 0.24).r;
	float grit = texture(grain, uv * 2.45).r;
	float light = clamp(0.52 + deep * 0.54 + knot * 0.29 + grit * 0.23, 0.48, 1.24);
	float glow = 1.0 - COLOR.a;
	vec3 tint = COLOR.rgb * mix(light, 1.0, glow);
	tint = mix(tint, vec3(1.0, 0.81, 0.60), scorch);
	tint = OUTPUT_IS_SRGB ? tint : pow(tint, vec3(2.2));
	ALBEDO = tint * (1.0 - deep_fog);
	METALLIC = clamp((COLOR.r - COLOR.b) * 0.92, 0.0, 0.36);
	ROUGHNESS = 0.55 + knot * 0.32 - glow * 0.31;
	EMISSION = tint * (glow * (0.97 + 0.15 * sin(TIME * 3.8 + stone.y * 2.0) + gleam) + scorch * 0.52) * (1.0 - deep_fog) + (OUTPUT_IS_SRGB ? vec3(0.134, 0.043, 0.081) : vec3(0.012, 0.002, 0.006)) * deep_fog;
}
