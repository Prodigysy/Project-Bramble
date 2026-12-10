shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float energy = 0.0;
uniform float clock = 0.0;
uniform float gather = 0.0;
uniform float release = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float radius = length(p);
	float angle = atan(p.y, p.x);
	float twist = angle * 5.0 + radius * 2.8 + clock * 0.65;
	float leaf = mix(0.68, 0.39, gather) + 0.09 * cos(twist) + 0.036 * sin(twist * 2.0);
	float veins = 1.0 - smoothstep(0.010, 0.046, abs(radius - leaf));
	float halo = 1.0 - smoothstep(0.10, 0.96, radius);
	float ember = smoothstep(0.18, 0.85, sin(twist + 2.7 * radius));
	float trace = 1.0 - smoothstep(0.01, 0.05, abs(radius - mix(0.94, 0.52, release)));
	float gleam = veins * ember + trace * release * 0.55 * ember;
	ALBEDO = mix(vec3(0.14, 0.31, 0.22), vec3(0.59, 0.82, 0.58), clamp(gleam, 0.0, 1.0));
	ALPHA = energy * (halo * 0.10 + gleam * 0.65);
}
