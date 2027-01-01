shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D pigment : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color;
uniform vec3 base_tone : source_color;
uniform float retouch;
uniform float person;
uniform float speech;

void fragment() {
	vec3 raw = texture(pigment, UV).rgb;
	float correction = smoothstep(0.01, 0.32, COLOR.r) * (1.0 - smoothstep(0.995, 1.0, raw.r)) * retouch;
	vec3 base = mix(raw, base_tone, correction);
	float head = smoothstep(1.43, 1.505, UV2.y);
	float skin = smoothstep(0.074, 0.36, base.r) * smoothstep(0.012, 0.148, base.g);
	float fiber = (1.0 - smoothstep(0.023, 0.132, max(raw.r, raw.b))) * head;
	float face = skin * head;
	float line = UV2.x + 0.061 * sin(UV2.y * 17.0 + UV2.x * 14.0 + person) + 0.004 * sin(UV2.y * 37.0 + UV2.x * 55.0);
	float strand_phase = line * 2950.0 + 2.7 * sin(line * 1987.0);
	float grooves = (sin(strand_phase) + 0.59 * sin(strand_phase * 1.72) + 0.42 * cos(strand_phase * 0.33)) * (1.0 - smoothstep(0.9, 4.2, fwidth(strand_phase)));
	float shadow = COLOR.g;
	if (person > 0.5 && person < 1.5 && UV2.y > 1.45 && UV2.y < 1.54 && abs(UV2.x) < 0.051) {
		float autumn = smoothstep(0.011, 0.09, raw.r) * (1.0 - smoothstep(0.04, 0.18, raw.g));
		base = mix(base, vec3(0.51, 0.265, 0.194), 0.32 * autumn);
	}
	vec3 shade = mix(vec3(1.0), vec3(0.69, 0.61, 0.57), shadow);
	vec3 blush = mix(vec3(1.0), vec3(1.0, 0.884, 0.832), skin * COLOR.b);
	vec3 tone = base * tint * shade * blush;
	if (person > 0.5 && person < 1.5) {
		vec2 lip = (UV2 - vec2(0.018, 1.505)) / vec2(0.011, 0.013);
		float mask = exp(-dot(lip, lip)) * 0.64;
		tone = mix(tone, vec3(0.31, 0.144, 0.105), mask);
	}
	if (head > 0.0 && COLOR.a > 0.01 && person > 0.5) {
		vec2 mouth = person < 1.5 ? vec2(-0.00368, 1.51136) : vec2(-0.00246, 1.49908);
		vec2 lip = (vec2(COLOR.a * 0.19 - 0.095, UV2.y) - mouth) / vec2(person < 1.5 ? 0.0207 : 0.021, 0.0063);
		float limit = 1.0 - smoothstep(0.71, 1.05, abs(lip.x));
		float bow = 1.0 - smoothstep(0.065, 0.354, abs(lip.x));
		float curve = lip.y - 0.17 * lip.x * lip.x + 0.07 * bow;
		float radius = abs(curve) / max(0.14, 1.0 - lip.x * lip.x);
		float stain = limit * (1.0 - smoothstep(0.72, 1.54, radius));
		vec3 rose = person < 1.5 ? vec3(0.405, 0.179, 0.149) : vec3(0.372, 0.154, 0.151);
		tone = mix(tone, rose * (0.95 - 0.17 * lip.y), stain * 0.36);
		float shine = limit * (1.0 - smoothstep(0.02, 0.31, abs(curve + 0.46))) * (0.4 + 0.6 * bow);
		tone += shine * vec3(0.048, 0.038, 0.033);
		float gap = 0.069 + speech * 0.26;
		tone = mix(tone, vec3(0.112, 0.039, 0.037), limit * (1.0 - smoothstep(0.014, gap + 0.061, radius)) * 0.86);
	}
	float highlight = clamp(0.25 + 0.75 * abs(NORMAL.y), 0.0, 1.0);
	vec3 strands = (tone + vec3(0.004, 0.003, 0.003)) * (0.79 + 0.41 * highlight + 0.22 * grooves);
	ALBEDO = mix(tone, strands, fiber);
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = mix(0.28, 0.225, skin) * (1.0 - correction) * (1.0 - 0.73 * face);
	ROUGHNESS = mix(0.56, 0.59, skin) - 0.082 * face + shadow * 0.078 - 0.109 * fiber + 0.054 * grooves * fiber;
	SPECULAR = mix(0.22, 0.255, skin) + 0.04 * fiber;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = ALBEDO * (0.066 + 0.064 * skin + 0.195 * face + 0.082 * edge);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
