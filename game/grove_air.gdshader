shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform int kind;
uniform float strength = 1.0;
varying float seed;

void vertex() {
	seed = fract(dot(MODEL_MATRIX[3].xz, vec2(4.127, 8.917)));
	float t = TIME + seed * 31.7;
	vec3 pos = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	if (kind == 0) {
		pos.x += sin(t * 0.31) * 0.68;
		VERTEX.y *= 0.25;
	} else if (kind == 2) {
		pos.y += (1.0 - fract(t * 0.13)) * 3.65;
		pos.xz += vec2(sin(t * 1.53), cos(t * 0.73)) * 0.69;
		VERTEX.x *= cos(t * 3.4);
		VERTEX.xy = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * VERTEX.xy;
	} else {
		pos.y += 0.23 + 0.43 * sin(t * 0.84);
		pos.xz += vec2(cos(t * 0.7), sin(t * 1.42)) * 0.52;
	}
	POSITION = PROJECTION_MATRIX * vec4((VIEW_MATRIX * vec4(pos,1.0)).xyz + VERTEX * size, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float t = TIME + seed * 31.7;
	float alpha;
	ALBEDO = COLOR.rgb;
	if (kind == 0) {
		float vapor = texture(cloud, UV * vec2(0.68, 0.39) + vec2(seed - TIME * 0.021, seed)).g;
		alpha = (1.0 - smoothstep(0.0, 0.98, dot(p,p))) * (0.075 + vapor * 0.21);
	} else if (kind == 2) {
		alpha = (1.0 - smoothstep(0.7, 0.93, abs(p.x) * 2.0 + p.y * p.y)) * sin(fract(t * 0.13) * 3.14159);
	} else {
		float r = length(p);
		float blink = 0.54 + 0.46 * sin(t * 1.86);
		alpha = (exp(-4.3 * r) + 1.0 - smoothstep(0.09, 0.23, r)) * blink;
		ALBEDO *= 1.45;
	}
	ALPHA = alpha * strength;
}
