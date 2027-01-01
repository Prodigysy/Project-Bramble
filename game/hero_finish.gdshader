shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D finish : filter_linear_mipmap_anisotropic;
uniform vec3 dye : source_color;
uniform vec3 hair_tone : source_color;
uniform vec3 iris : source_color;
uniform vec3 eyelid : source_color;
uniform vec4 eye_size;
uniform vec4 features;
uniform float metal_weight;
uniform float fabric_depth;
uniform float hair_mix;
uniform float blink;
uniform float gaze;
uniform bool martlet;
varying vec4 fitted;

void vertex() {
	fitted = vec4(UV2, 0.1, COLOR.a * 2.0 - 1.0);
}

float soft_disc(vec2 at, vec2 scale) {
	vec2 d = at / scale;
	return 1.0 - smoothstep(0.13, 1.0, dot(d, d));
}

void fragment() {
	vec3 base = texture(paint, UV).rgb;
	vec2 orm = texture(finish, UV).gb;
	float proximity = smoothstep(0.19, 0.94, abs(PROJECTION_MATRIX[1].y));
	float skin = smoothstep(0.07, 0.83, fitted.w);
	float hair = smoothstep(0.12, 0.81, -fitted.w);
	float face = skin;
	float metal = smoothstep(0.11, 0.67, orm.y) * (1.0 - max(skin, hair));
	float cloth = (1.0 - metal) * (1.0 - skin) * (1.0 - hair);
	float edge = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	vec3 dyed = base * dye * COLOR.rgb;
	vec3 patina = mix(vec3(0.89, 0.99, 1.08), vec3(1.19, 1.02, 0.76), smoothstep(0.015, 0.17, base.r - base.b));
	dyed *= mix(vec3(1.0), patina, metal);
	vec3 hair_color = mix(base * dye, hair_tone, hair_mix);
	if (hair_mix > 0.51 && hair > 0.01) {
		hair_color = mix(hair_color, textureLod(paint, UV, 2.65).rgb * dye, 0.48 * proximity);
	}
	float shadow = 1.0 - smoothstep(0.006, 0.063, fitted.y);
	hair_color *= 1.0 - shadow * 0.128;
	dyed = mix(dyed, hair_color, hair);
	vec3 skin_color = base * features.rgb;
	float warmth = soft_disc(vec2(abs(fitted.x) - eye_size.x * 1.25, fitted.y + 0.019), vec2(0.029, 0.017));
	skin_color *= mix(vec3(1.0), vec3(1.028, 0.982, 0.985), warmth * face);
	float mouth = soft_disc(vec2(fitted.x, fitted.y + features.w), vec2(0.0215, 0.0068));
	skin_color *= mix(vec3(1.0), vec3(0.975, 0.913, 0.926), mouth * face);
	dyed = mix(dyed, skin_color, skin);
	vec2 local = (vec2(abs(fitted.x), fitted.y) - vec2(eye_size.x, 0.0)) / eye_size.yz;
	local.y -= local.x * eye_size.w;
	float sparkle = 0.0;
	if (abs(local.x) < 1.3 && abs(local.y) < 1.9 && face > 0.1) {
		float exterior = (1.0 - smoothstep(0.79, 1.21, abs(local.x))) * face * proximity;
		float arc = max(0.0, 1.0 - local.x * local.x);
		float crease = 0.92 * arc - 1.33 * blink * arc - 0.14;
		float lower = -0.61 * arc - 0.14 + blink * 0.2 * arc;
		float lid = (1.0 - smoothstep(0.04, 0.26, abs(local.y - crease))) * exterior;
		float aperture = smoothstep(lower - 0.17, lower + 0.18, local.y) * (1.0 - smoothstep(crease - 0.14, crease + 0.12, local.y));
		vec2 pupil = vec2((local.x - sign(fitted.x) * gaze) * eye_size.y / eye_size.z, local.y - 0.035);
		float radius = length(pupil);
		float ring = (1.0 - smoothstep(0.77, 1.0, radius)) * aperture * exterior;
		vec3 limbal = iris * mix(0.23, 0.745, (1.0 - smoothstep(0.71, 0.97, radius))) * (0.17 + 0.83 * smoothstep(0.33, 0.61, radius));
		float coverage = (1.0 - smoothstep(0.79, 1.35, abs(local.y))) * smoothstep(crease - 0.36, crease + 0.025, local.y);
		skin_color = mix(dyed, eyelid * (0.87 + local.y * 0.09), exterior * blink * coverage);
		dyed = mix(skin_color, limbal, 0.74 * ring);
		dyed *= 1.0 - lid * 0.64;
		sparkle = ring * soft_disc(pupil - vec2(-0.31 * sign(fitted.x), 0.36), vec2(0.29)) * 0.49;
	}
	float fold = clamp(abs(dFdx(fitted.y)) + abs(dFdy(fitted.y)), 0.00001, 0.007);
	float weave = cloth * (1.0 - smoothstep(0.00032, 0.00123, fold)) * proximity;
	float thread = sin(dot(fitted.xyz, vec3(1500.0, 2630.0, 1270.0))) * sin(dot(fitted.xyz, vec3(2950.0, -1170.0, 1137.0)));
	dyed *= 1.0 + thread * weave * 0.042;
	ALBEDO = dyed;
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = mix(mix(fabric_depth, 0.48, hair), 0.095, skin);
	METALLIC = mix(orm.y * 0.28, metal_weight, metal) * (1.0 - max(skin, hair));
	ROUGHNESS = mix(clamp(orm.x * 0.86 + 0.074, 0.36, 0.86), 0.36, metal);
	ROUGHNESS = mix(mix(ROUGHNESS, 0.57, hair), 0.714, skin);
	SPECULAR = mix(mix(0.32, 0.45, metal), 0.17, skin);
	float rim = smoothstep(0.43, 0.946, edge);
	float range_boost = 1.0 - smoothstep(0.16, 0.43, abs(PROJECTION_MATRIX[1].y));
	vec3 hue = mix(vec3(0.29, 0.54, 0.64), vec3(0.97, 0.68, 0.366), smoothstep(-0.3, 0.7, NORMAL.x));
	float sheen = (rim * (0.119 + 0.113 * hair + 0.055 * metal) + 0.014 + 0.019 * hair) * (1.0 - 0.76 * skin);
	if (martlet) {
		sheen *= 1.38;
	}
	float nose = soft_disc(vec2(fitted.x, fitted.y + features.w * 0.59), vec2(0.016, 0.012));
	EMISSION = hue * sheen * (1.0 + range_boost * 0.51) + dyed * skin * (0.088 + 0.135 * nose) + vec3(1.0, 0.94, 0.84) * sparkle;
}
