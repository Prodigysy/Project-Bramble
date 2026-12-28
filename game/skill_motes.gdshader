shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

varying vec4 style;
varying vec4 pigment;
varying float altitude;

float dust(vec2 p) {
	vec3 v = fract(p.xyx * vec3(0.103, 0.097, 0.113));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float smoke(vec2 p) {
	vec2 tile = floor(p);
	vec2 f = fract(p);
	f *= f * (3.0 - 2.0 * f);
	return mix(mix(dust(tile), dust(tile + vec2(1.0, 0.0)), f.x),
		mix(dust(tile + vec2(0.0, 1.0)), dust(tile + 1.0), f.x), f.y);
}

void vertex() {
	style = INSTANCE_CUSTOM;
	pigment = COLOR;
	float c = cos(style.y);
	float s = sin(style.y);
	vec3 x = (INV_VIEW_MATRIX[0].xyz * c + INV_VIEW_MATRIX[1].xyz * s) * length(MODEL_MATRIX[0].xyz);
	vec3 y = (INV_VIEW_MATRIX[1].xyz * c - INV_VIEW_MATRIX[0].xyz * s) * length(MODEL_MATRIX[1].xyz);
	altitude = style.w + x.y * VERTEX.x + y.y * VERTEX.y;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x, 0.0), vec4(y, 0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float mask = 1.0 - smoothstep(0.0, 1.0, r);
	float halo = mask * mask;
	float line = 0.0;
	float core = 0.0;
	vec3 tint = pigment.rgb;
	if (style.x < 0.5) {
		float glint = length(vec2(p.x + p.y * 0.52, p.y * 0.37));
		core = 1.0 - smoothstep(0.006, 0.15, glint);
		line = halo * 0.77 + core * mask;
	} else if (style.x < 1.5) {
		float path = p.x + 0.39 * p.y * p.y - 0.09;
		float leaf = abs(path) * 1.48 + abs(p.y + 0.06);
		line = 1.0 - smoothstep(0.58, 0.91, leaf);
		tint *= 0.44 + smoothstep(-0.2, 0.13, path) * 0.56;
		core = (1.0 - smoothstep(0.01, 0.17, abs(path))) * mask * 0.52;
	} else if (style.x < 2.5) {
		float bead = 1.0 - smoothstep(0.51, 0.78, r);
		float film = smoothstep(0.27, 0.69, r);
		core = 1.0 - smoothstep(0.01, 0.26, distance(p, vec2(-0.24, -0.31)));
		tint *= 0.37 + 0.60 * film + 0.21 * p.y;
		line = bead * (0.57 + film * 0.43 + core);
	} else if (style.x < 3.5) {
		float edge = abs(p.x) + 0.33 * abs(p.y);
		core = (1.0 - smoothstep(0.03, 0.21, edge)) * smoothstep(-0.45, 0.1, p.y);
		line = (1.0 - smoothstep(0.1, 0.4, edge)) * (0.71 + 0.28 * p.y) + halo * 0.43;
	} else if (style.x < 4.5) {
		line = halo * smoothstep(0.03, 0.18, altitude);
	} else if (style.x < 5.5) {
		vec2 drift = vec2(style.w * 1.4, style.z * 0.82);
		float curl = smoke(p * 2.65 + drift);
		float fleck = smoke(p * 6.7 - drift + curl * 1.7);
		float fog = curl * 0.64 + fleck * 0.36;
		line = smoothstep(0.0, 0.66, 0.41 - r + fog) * (0.44 + fog) * (1.0 - smoothstep(0.74, 1.0, r)) * smoothstep(0.04, 0.36, altitude);
		tint *= 0.58 + 0.46 * fog - p.y * 0.18;
	} else {
		float splinter = max(abs(p.x + 0.27 * p.y) * 1.47, abs(p.y - p.x * 0.32));
		line = 1.0 - smoothstep(0.53, 0.79, splinter + 0.32 * abs(p.x - p.y));
		tint *= 0.31 + 0.35 * step(0.0, p.x) + 0.34 * step(p.y, -0.18);
	}
	ALBEDO = mix(tint, vec3(0.97, 0.90, 0.77), core * 0.61);
	ALPHA = clamp(line * pigment.a, 0.0, 1.0);
}
